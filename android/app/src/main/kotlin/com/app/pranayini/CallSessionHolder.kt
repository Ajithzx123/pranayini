package com.app.pranayini

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

/**
 * CallSessionHolder — NATIVE SOURCE OF TRUTH for call state.
 *
 * This singleton survives process death via SharedPreferences and
 * survives configuration changes via static memory. It is the ONLY
 * place that knows whether a call is active.
 *
 * WhatsApp/Telegram principle: Native > Flutter for truth.
 */
object CallSessionHolder {

    private const val PREFS_NAME = "call_session_prefs"
    private const val KEY_SESSION_JSON = "active_call_session"

    // In-memory cache (fastest path)
    @Volatile
    private var cachedSession: CallSession? = null

    data class CallSession(
        val callId: String,
        val callerId: String,
        val receiverId: String,
        val callerName: String,
        val callerImage: String,
        val receiverName: String,
        val receiverImage: String,
        val callType: String,       // "audio" or "video"
        val callMode: String,       // "private" or "random"
        val callerRole: String,
        val receiverRole: String,
        val connectedAtMs: Long,    // epoch millis when call connected
        val stage: String,          // "incoming", "outgoing", "connected"
        val route: String,          // Flutter route to restore
    ) {
        fun toJson(): JSONObject {
            return JSONObject().apply {
                put("callId", callId)
                put("callerId", callerId)
                put("receiverId", receiverId)
                put("callerName", callerName)
                put("callerImage", callerImage)
                put("receiverName", receiverName)
                put("receiverImage", receiverImage)
                put("callType", callType)
                put("callMode", callMode)
                put("callerRole", callerRole)
                put("receiverRole", receiverRole)
                put("connectedAtMs", connectedAtMs)
                put("stage", stage)
                put("route", route)
            }
        }

        fun toMap(): Map<String, Any> {
            return mapOf(
                "callId" to callId,
                "callerId" to callerId,
                "receiverId" to receiverId,
                "callerfullName" to callerName,
                "callerImage" to callerImage,
                "receiverName" to receiverName,
                "receiverImage" to receiverImage,
                "callType" to callType,
                "callMode" to callMode,
                "callerRole" to callerRole,
                "receiverRole" to receiverRole,
                "callConnectedAtMs" to connectedAtMs,
                "stage" to stage,
                "route" to route,
                "_restoredCallSession" to true,
            )
        }

        companion object {
            fun fromJson(json: JSONObject): CallSession {
                return CallSession(
                    callId = json.optString("callId", ""),
                    callerId = json.optString("callerId", ""),
                    receiverId = json.optString("receiverId", ""),
                    callerName = json.optString("callerName", ""),
                    callerImage = json.optString("callerImage", ""),
                    receiverName = json.optString("receiverName", ""),
                    receiverImage = json.optString("receiverImage", ""),
                    callType = json.optString("callType", "audio"),
                    callMode = json.optString("callMode", "private"),
                    callerRole = json.optString("callerRole", ""),
                    receiverRole = json.optString("receiverRole", ""),
                    connectedAtMs = json.optLong("connectedAtMs", 0L),
                    stage = json.optString("stage", "connected"),
                    route = json.optString("route", ""),
                )
            }
        }
    }

    // ──────────────────── READ ────────────────────

    fun hasActiveCall(): Boolean = cachedSession != null

    fun getActiveSession(): CallSession? = cachedSession

    /**
     * Restore from SharedPreferences (call on service restart / app cold start).
     * Returns the session if valid, null otherwise.
     */
    fun restoreFromDisk(context: Context): CallSession? {
        if (cachedSession != null) return cachedSession

        val prefs = getPrefs(context)
        val raw = prefs.getString(KEY_SESSION_JSON, null) ?: return null

        return try {
            val json = JSONObject(raw)
            val session = CallSession.fromJson(json)

            // TTL check: connected sessions expire after 2 hours
            val ageMs = System.currentTimeMillis() - session.connectedAtMs
            val ttlMs = if (session.stage == "connected") 2 * 60 * 60 * 1000L else 2 * 60 * 1000L

            if (ageMs > ttlMs) {
                clearSession(context)
                null
            } else {
                cachedSession = session
                session
            }
        } catch (e: Exception) {
            clearSession(context)
            null
        }
    }

    // ──────────────────── WRITE ────────────────────

    /**
     * Set the active call session. This is the ONLY way to start a call from native's perspective.
     * Returns false if a call is already active (single-call guard).
     */
    fun setSession(context: Context, session: CallSession): Boolean {
        // SINGLE-CALL GUARD: If there's already an active call with a DIFFERENT callId, reject.
        val existing = cachedSession
        if (existing != null && existing.callId != session.callId) {
            android.util.Log.w("CallSessionHolder", 
                "BLOCKED: Tried to start call ${session.callId} while ${existing.callId} is active")
            return false
        }

        cachedSession = session
        persistToDisk(context, session)
        return true
    }

    /**
     * Update session stage (e.g., from "outgoing" to "connected").
     */
    fun updateStage(context: Context, stage: String, connectedAtMs: Long? = null) {
        val current = cachedSession ?: return
        val updated = current.copy(
            stage = stage,
            connectedAtMs = connectedAtMs ?: current.connectedAtMs
        )
        cachedSession = updated
        persistToDisk(context, updated)
    }

    /**
     * Clear the session. Called when the call ends.
     */
    fun clearSession(context: Context) {
        cachedSession = null
        getPrefs(context).edit().remove(KEY_SESSION_JSON).apply()
    }

    // ──────────────────── INTERNAL ────────────────────

    private fun persistToDisk(context: Context, session: CallSession) {
        getPrefs(context).edit()
            .putString(KEY_SESSION_JSON, session.toJson().toString())
            .apply()
    }

    private fun getPrefs(context: Context): SharedPreferences {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }
}
