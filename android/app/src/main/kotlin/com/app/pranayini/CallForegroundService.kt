package com.app.pranayini

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/**
 * CallForegroundService — Persistent foreground service that keeps the call alive.
 *
 * Responsibilities:
 * 1. Keeps the process alive via START_STICKY + WakeLock
 * 2. Reads its state from CallSessionHolder (native source of truth)
 * 3. Shows ongoing notification with tap-to-return and end-call actions
 * 4. On restart after kill, restores from CallSessionHolder disk state
 *
 * This service does NOT own call state. CallSessionHolder does.
 */
class CallForegroundService : Service() {

    companion object {
        private const val TAG = "CallForegroundService"
        private const val CHANNEL_ID = "CallForegroundServiceChannel"
        private const val NOTIFICATION_ID = 101

        const val ACTION_START = "com.app.pranayini.ACTION_START_CALL_SERVICE"
        const val ACTION_STOP = "com.app.pranayini.ACTION_STOP_CALL_SERVICE"
        const val ACTION_END_CALL = "com.app.pranayini.ACTION_END_CALL"

        fun start(context: Context, callerName: String?, isVideo: Boolean) {
            val intent = Intent(context, CallForegroundService::class.java).apply {
                action = ACTION_START
                putExtra("callerName", callerName ?: "Ongoing Call")
                putExtra("isVideo", isVideo)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            val intent = Intent(context, CallForegroundService::class.java).apply {
                action = ACTION_STOP
            }
            context.stopService(intent)
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        Log.d(TAG, "Service created")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action

        when (action) {
            ACTION_STOP, ACTION_END_CALL -> {
                Log.d(TAG, "Stopping service via action: $action")
                if (action == ACTION_END_CALL) {
                    // == NATIVE END CALL HANDLING ==
                    // 1. Try to notify Flutter (if alive) via broadcast
                    val broadcastIntent = Intent("com.app.pranayini.CALL_ACTION").apply {
                        putExtra("action", "end_call")
                        setPackage(packageName)
                    }
                    sendBroadcast(broadcastIntent)

                    // 2. Notify backend server to terminate the call so the other
                    //    party is not left waiting. This uses a background thread
                    //    with HttpURLConnection (no extra dependencies needed).
                    //    Flutter may or may not be alive — this is the fallback.
                    val session = CallSessionHolder.getActiveSession()
                    if (session != null) {
                        notifyBackendCallEnded(session)
                    }
                }
                CallSessionHolder.clearSession(applicationContext)
                stopSelf()
                return START_NOT_STICKY
            }

            ACTION_START, null -> {
                val callerName = intent?.getStringExtra("callerName")
                    ?: CallSessionHolder.getActiveSession()?.receiverName
                    ?: "Ongoing Call"
                val isVideo = intent?.getBooleanExtra("isVideo", false)
                    ?: (CallSessionHolder.getActiveSession()?.callType == "video")

                // On system restart (intent == null), restore from disk
                if (intent == null || intent.action == null) {
                    Log.d(TAG, "Service restarted by system — restoring from disk")
                    CallSessionHolder.restoreFromDisk(applicationContext)
                }

                if (!CallSessionHolder.hasActiveCall()) {
                    Log.d(TAG, "No active session — stopping service")
                    stopSelf()
                    return START_NOT_STICKY
                }

                acquireWakeLock()
                showNotification(callerName, isVideo)
                return START_STICKY
            }

            else -> return START_STICKY
        }
    }

    override fun onDestroy() {
        Log.d(TAG, "Service destroyed")
        releaseWakeLock()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onTaskRemoved(rootIntent: Intent?) {
        Log.d(TAG, "Task removed — rescheduling service restart to keep call alive")
        // Even with START_STICKY, some aggressive OEM launchers kill services
        // when the task is removed. Schedule an AlarmManager restart as a safeguard.
        try {
            val restartIntent = Intent(applicationContext, CallForegroundService::class.java).apply {
                action = ACTION_START
                setPackage(packageName)
            }
            val restartPendingIntent = PendingIntent.getService(
                applicationContext,
                1,
                restartIntent,
                PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE
            )
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.set(
                AlarmManager.ELAPSED_REALTIME,
                android.os.SystemClock.elapsedRealtime() + 1000L,
                restartPendingIntent
            )
            Log.d(TAG, "Service restart alarm scheduled")
        } catch (e: Exception) {
            Log.w(TAG, "Failed to schedule service restart: ${e.message}")
        }
        super.onTaskRemoved(rootIntent)
    }

    // ──────────────────── Backend HTTP notification ────────────────────

    /**
     * Sends a best-effort HTTP POST to notify the backend the call ended.
     * Called when the user taps "End Call" on the notification while Flutter
     * may be dead. Runs on a background thread — failures are logged and ignored.
     */
    private fun notifyBackendCallEnded(session: CallSessionHolder.CallSession) {
        thread(name = "NativeEndCallHttp") {
            try {
                val baseUrl = "https://safetyhash.com/"
                val url = URL("${baseUrl}api/call/terminate")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.setRequestProperty("Content-Type", "application/json; charset=utf-8")
                conn.doOutput = true
                conn.connectTimeout = 5000
                conn.readTimeout = 5000

                // Read stored auth token from shared preferences if available
                val prefs = applicationContext.getSharedPreferences(
                    "call_session_prefs", Context.MODE_PRIVATE
                )
                val authToken = prefs.getString("auth_token", null)
                if (!authToken.isNullOrEmpty()) {
                    conn.setRequestProperty("x-auth-token", "Bearer $authToken")
                }

                val payload = """
                    {
                        "callId": "${session.callId}",
                        "callerId": "${session.callerId}",
                        "receiverId": "${session.receiverId}",
                        "callType": "${session.callType}",
                        "callMode": "${session.callMode}",
                        "callerRole": "${session.callerRole}",
                        "receiverRole": "${session.receiverRole}",
                        "terminatedBy": "native"
                    }
                """.trimIndent()

                val writer = OutputStreamWriter(conn.outputStream, "UTF-8")
                writer.write(payload)
                writer.flush()
                writer.close()

                val responseCode = conn.responseCode
                Log.d(TAG, "notifyBackendCallEnded HTTP response: $responseCode")
                conn.disconnect()
            } catch (e: Exception) {
                // Best-effort — failure is acceptable (Zego heartbeat will detect disconnection)
                Log.w(TAG, "notifyBackendCallEnded failed (non-critical): ${e.message}")
            }
        }
    }

    // ──────────────────── Notification ────────────────────

    private fun showNotification(callerName: String, isVideo: Boolean) {
        // Tap → return to app with restoration flag
        val returnIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("from_call_notification", true)
        }
        val returnPendingIntent = PendingIntent.getActivity(
            this, 0, returnIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // "End Call" button on notification
        val endCallIntent = Intent(this, CallForegroundService::class.java).apply {
            action = ACTION_END_CALL
        }
        val endCallPendingIntent = PendingIntent.getService(
            this, 1, endCallIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val callTypeText = if (isVideo) "Video" else "Audio"
        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("$callTypeText Call Active")
            .setContentText(callerName)
            .setSmallIcon(android.R.drawable.sym_call_incoming)
            .setContentIntent(returnPendingIntent)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "End Call",
                endCallPendingIntent
            )
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val serviceType = if (isVideo) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
            } else {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            }
            startForeground(NOTIFICATION_ID, notification, serviceType)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    // ──────────────────── Wake Lock ────────────────────

    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "Pranayini::CallWakeLock"
        )
        wakeLock?.acquire(30 * 60 * 1000L) // 30-minute max
    }

    private fun releaseWakeLock() {
        if (wakeLock?.isHeld == true) {
            wakeLock?.release()
        }
        wakeLock = null
    }

    // ──────────────────── Notification Channel ────────────────────

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Call Service Channel",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Shows ongoing call notification"
                setShowBadge(false)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }
}
