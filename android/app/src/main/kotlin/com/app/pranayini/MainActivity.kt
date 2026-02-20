//package com.app.pranayini
//
//import io.flutter.embedding.android.FlutterFragmentActivity
//
//class MainActivity: FlutterFragmentActivity()


package com.app.pranayini

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity — The bridge between native (source of truth) and Flutter (client).
 *
 * MethodChannel "com.app.pranayini/call_service":
 *   - getCurrentCall   → returns Map of active call or null
 *   - hasActiveCall     → returns boolean
 *   - startService      → registers session in CallSessionHolder + starts foreground service
 *   - stopService       → clears session + stops foreground service
 *   - setCallSession    → sets/updates call session data in native holder
 *   - clearCallSession  → clears call session without stopping service
 *   - forceSpeakerOn    → forces speaker on via AudioManager
 *
 * MethodChannel "ringtone_channel":
 *   - playRingtone / stopRingtone
 *
 * EventChannel "com.app.pranayini/call_events":
 *   - Streams call actions from notification (e.g., "end_call")
 */
class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val TAG = "MainActivity"
        private const val CALL_SERVICE_CHANNEL = "com.app.pranayini/call_service"
        private const val RINGTONE_CHANNEL = "ringtone_channel"
        private const val CALL_EVENTS_CHANNEL = "com.app.pranayini/call_events"
        const val ENGINE_ID = "pranayini_cached_engine"
    }

    private var ringtone: Ringtone? = null
    private var callActionReceiver: BroadcastReceiver? = null
    private var eventSink: EventChannel.EventSink? = null

    // ══════════════════════════════════════════════
    // CACHED ENGINE — Keeps Dart isolate alive across Activity destruction
    //
    // When the user swipes the app from recents during a call, the Activity
    // is destroyed but the process stays alive (foreground service). By caching
    // the FlutterEngine, the Dart isolate (and Socket.IO + Zego SDK) survives.
    // When the user returns, the new Activity re-attaches to the same engine.
    // ══════════════════════════════════════════════

    override fun onCreate(savedInstanceState: Bundle?) {
        if (!FlutterEngineCache.getInstance().contains(ENGINE_ID)) {
            Log.d(TAG, "Creating and caching FlutterEngine")
            val engine = FlutterEngine(applicationContext)
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint.createDefault()
            )
            FlutterEngineCache.getInstance().put(ENGINE_ID, engine)
        } else {
            Log.d(TAG, "Reusing cached FlutterEngine — Dart isolate still alive")
        }
        super.onCreate(savedInstanceState)
    }

    override fun getCachedEngineId(): String? = ENGINE_ID

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Restore session from disk on engine configure (cold start)
        CallSessionHolder.restoreFromDisk(applicationContext)

        setupCallServiceChannel(flutterEngine)
        setupRingtoneChannel(flutterEngine)
        setupCallEventsChannel(flutterEngine)
        registerCallActionReceiver()
    }

    // ══════════════════════════════════════════════
    // CALL SERVICE CHANNEL — The main bridge
    // ══════════════════════════════════════════════

    private fun setupCallServiceChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CALL_SERVICE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                // ──── PRIMARY: Query native for active call ────
                "getCurrentCall" -> {
                    val session = CallSessionHolder.getActiveSession()
                        ?: CallSessionHolder.restoreFromDisk(applicationContext)

                    if (session != null) {
                        result.success(session.toMap())
                    } else {
                        result.success(null)
                    }
                }

                "hasActiveCall" -> {
                    val has = CallSessionHolder.hasActiveCall()
                        || CallSessionHolder.restoreFromDisk(applicationContext) != null
                    result.success(has)
                }

                // ──── Set call session in native (single-call guard) ────
                "setCallSession" -> {
                    val args = call.arguments as? Map<*, *>
                    if (args == null) {
                        result.error("INVALID_ARGS", "Arguments required", null)
                        return@setMethodCallHandler
                    }

                    val callId = args["callId"]?.toString()?.trim().orEmpty()
                    if (callId.isEmpty()) {
                        Log.w(TAG, "setCallSession ignored: empty callId")
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    val session = CallSessionHolder.CallSession(
                        callId = callId,
                        callerId = args["callerId"]?.toString() ?: "",
                        receiverId = args["receiverId"]?.toString() ?: "",
                        callerName = args["callerfullName"]?.toString() ?: "",
                        callerImage = args["callerImage"]?.toString() ?: "",
                        receiverName = args["receiverName"]?.toString() ?: "",
                        receiverImage = args["receiverImage"]?.toString() ?: "",
                        callType = args["callType"]?.toString() ?: "audio",
                        callMode = args["callMode"]?.toString() ?: "private",
                        callerRole = args["callerRole"]?.toString() ?: "",
                        receiverRole = args["receiverRole"]?.toString() ?: "",
                        connectedAtMs = (args["callConnectedAtMs"] as? Long)
                            ?: System.currentTimeMillis(),
                        stage = args["stage"]?.toString() ?: "connected",
                        route = args["route"]?.toString() ?: "",
                    )

                    val allowed = CallSessionHolder.setSession(applicationContext, session)
                    if (allowed) {
                        result.success(true)
                    } else {
                        // SINGLE-CALL GUARD: Call blocked
                        result.success(false)
                    }
                }

                "clearCallSession" -> {
                    CallSessionHolder.clearSession(applicationContext)
                    result.success(true)
                }

                // ──── Foreground Service control ────
                "startService" -> {
                    val callerName = call.argument<String>("callerName")
                    val isVideo = call.argument<Boolean>("isVideo") ?: false

                    // Persist auth token for native end-call HTTP fallback
                    val authToken = call.argument<String>("authToken")
                    if (!authToken.isNullOrEmpty()) {
                        applicationContext.getSharedPreferences(
                            "call_session_prefs", Context.MODE_PRIVATE
                        ).edit().putString("auth_token", authToken).apply()
                        Log.d(TAG, "Auth token stored for native use")
                    }

                    // Also set/update session if passed
                    val callId = call.argument<String>("callId")?.trim()
                    if (!callId.isNullOrEmpty()) {
                        val session = CallSessionHolder.CallSession(
                            callId = callId,
                            callerId = call.argument<String>("callerId") ?: "",
                            receiverId = call.argument<String>("receiverId") ?: "",
                            callerName = call.argument<String>("callerfullName") ?: callerName ?: "",
                            callerImage = call.argument<String>("callerImage") ?: "",
                            receiverName = call.argument<String>("receiverName") ?: callerName ?: "",
                            receiverImage = call.argument<String>("receiverImage") ?: "",
                            callType = call.argument<String>("callType") ?: if (isVideo) "video" else "audio",
                            callMode = call.argument<String>("callMode") ?: "private",
                            callerRole = call.argument<String>("callerRole") ?: "",
                            receiverRole = call.argument<String>("receiverRole") ?: "",
                            connectedAtMs = System.currentTimeMillis(),
                            stage = call.argument<String>("stage") ?: "connected",
                            route = call.argument<String>("route") ?: "",
                        )
                        val allowed = CallSessionHolder.setSession(applicationContext, session)
                        if (!allowed) {
                            Log.w(TAG, "startService blocked — another call is active")
                            result.success("BLOCKED")
                            return@setMethodCallHandler
                        }
                    }

                    CallForegroundService.start(applicationContext, callerName, isVideo)
                    result.success("Service Started")
                }

                "stopService" -> {
                    CallSessionHolder.clearSession(applicationContext)
                    CallForegroundService.stop(applicationContext)
                    result.success("Service Stopped")
                }

                // ──── Audio control ────
                "forceSpeakerOn" -> {
                    val audioManager = applicationContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
                    audioManager.isSpeakerphoneOn = true
                    Log.d(TAG, "FORCE SPEAKER: mode=${audioManager.mode}, speaker=${audioManager.isSpeakerphoneOn}")
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    // ══════════════════════════════════════════════
    // RINGTONE CHANNEL
    // ══════════════════════════════════════════════

    private fun setupRingtoneChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            RINGTONE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "playRingtone" -> {
                    try {
                        val notification: Uri = RingtoneManager.getDefaultUri(
                            RingtoneManager.TYPE_RINGTONE
                        )
                        ringtone = RingtoneManager.getRingtone(applicationContext, notification)
                        ringtone?.play()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("RINGTONE_ERROR", e.message, null)
                    }
                }
                "stopRingtone" -> {
                    try {
                        ringtone?.stop()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("RINGTONE_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    // ══════════════════════════════════════════════
    // CALL EVENTS CHANNEL — streams from notification actions
    // ══════════════════════════════════════════════

    private fun setupCallEventsChannel(flutterEngine: FlutterEngine) {
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CALL_EVENTS_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    // ══════════════════════════════════════════════
    // BROADCAST RECEIVER — notification end-call action
    // ══════════════════════════════════════════════

    private fun registerCallActionReceiver() {
        callActionReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val action = intent?.getStringExtra("action")
                Log.d(TAG, "BroadcastReceiver got action: $action")
                if (action == "end_call") {
                    // Forward to Flutter via EventChannel
                    eventSink?.success(mapOf("action" to "end_call"))
                }
            }
        }

        val filter = IntentFilter("com.app.pranayini.CALL_ACTION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(callActionReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(callActionReceiver, filter)
        }
    }

    // ══════════════════════════════════════════════
    // Handle notification tap → restore call screen
    // ══════════════════════════════════════════════

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra("from_call_notification", false)) {
            Log.d(TAG, "Returning to call from notification tap — signalling Flutter")
            // Send a dedicated event so Flutter navigates to the call screen.
            // This covers the edge case where the app is already in the foreground
            // but on a different screen (lifecycle `resumed` event won't fire again).
            eventSink?.success(mapOf("action" to "restore_call"))
        }
    }

    override fun onDestroy() {
        ringtone?.stop()
        callActionReceiver?.let {
            try { unregisterReceiver(it) } catch (_: Exception) {}
        }
        super.onDestroy()
    }
}
