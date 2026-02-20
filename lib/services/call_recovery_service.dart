import 'dart:async';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/services/native_call_bridge.dart';
import 'package:talk_in/socket/socket_emit.dart';
import 'package:talk_in/utils/call_session_manager.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/utils.dart';

/// CallRecoveryService — Restores in-progress call screens after the app is
/// killed or backgrounded.
///
/// When the user kills the app during a call, the Android foreground service
/// (CallForegroundService) keeps the process alive. The native Zego SDK
/// continues streaming audio/video. On return, this service navigates to the
/// appropriate call screen so Dart re-joins the still-active Zego room.
///
/// We do NOT emit callTerminated when restoring — the other party's call is
/// still live and should not be disrupted.
class CallRecoveryService {
  static StreamSubscription? _nativeActionSub;
  static bool _restorationInProgress = false;

  /// Call this in every entry point where the user might return to the app:
  ///   - main() after initialization
  ///   - Bottom bar controller onInit
  ///   - onResume lifecycle handler
  ///
  /// It is safe to call multiple times — it will not double-navigate.
  static Future<void> tryRestoreActiveCall() async {
    // Prevent concurrent restoration attempts
    if (_restorationInProgress) return;

    try {
      // If we're already on a call screen, the call is alive — do nothing
      if (_isOnCallScreen()) {
        log('CallRecoveryService: Already on call screen — skipping');
        return;
      }

      // Only restore if the user is logged in to avoid navigating before auth
      if ((Database.loginUserId ?? '').isEmpty) {
        log('CallRecoveryService: User not logged in — skipping restore');
        return;
      }

      // Check for active sessions (both native and Flutter)
      final nativeSession = await NativeCallBridge.getCurrentCall();
      final flutterSession = CallSessionManager.readValidSession();

      if (nativeSession == null && flutterSession == null) {
        return; // Nothing to restore
      }

      log('CallRecoveryService: Found active session — restoring call screen');
      log('CallRecoveryService: native=$nativeSession, flutter=${flutterSession?.route}');

      _restorationInProgress = true;

      // ══════════════════════════════════════════════════════════════════
      // RESTORE CALL SCREEN
      //
      // The Android foreground service (stopWithTask=false) keeps the
      // process alive when the task is killed. The native Zego SDK
      // continues running. We navigate back to the call screen so the
      // Dart layer re-joins the still-active Zego room.
      //
      // If the process truly died (e.g. OOM kill), the call screen
      // controller's loginRoom() will handle the Zego re-join failure
      // gracefully and show a toast.
      //
      // IMPORTANT: We do NOT emit callTerminated here — the other party
      // may still be in a live call. Only clear local state if we cannot
      // restore (error path below).
      // ══════════════════════════════════════════════════════════════════

      // Build restore arguments — prefer native session (persists across OOM kills)
      Map<String, dynamic> restoreArgs;
      String targetRoute;

      if (nativeSession != null) {
        restoreArgs = Map<String, dynamic>.from(nativeSession);
        targetRoute = nativeSession['route']?.toString() ??
            ((nativeSession['callType'] == 'video') ? AppRoutes.videoCallScreen : AppRoutes.voiceCallScreen);
      } else {
        restoreArgs = Map<String, dynamic>.from(flutterSession!.arguments);
        targetRoute = flutterSession.route;
      }

      // Mark as restored so controllers skip coin-cut on first tick
      // and handle Zego re-join gracefully (no re-emit of outgoing ringing, etc.)
      restoreArgs[CallSessionManager.restoredFlagKey] = true;

      log('CallRecoveryService: Navigating to restored call screen: $targetRoute');

      // Navigate on top of current screen
      await Get.toNamed(targetRoute, arguments: restoreArgs);
    } catch (e) {
      log('CallRecoveryService: Error during recovery: $e');
      // On unrecoverable error, clear local state only (no server emit)
      try {
        await NativeCallBridge.clearCallSession();
        await NativeCallBridge.stopService();
        await CallSessionManager.clear();
        CallSessionHolder.setCachedSession(null);
      } catch (_) {}
    } finally {
      _restorationInProgress = false;
    }
  }

  /// Clears stale native/Flutter call sessions if user is NOT currently
  /// on any call screen. Safe to call from anywhere — it's a no-op if
  /// a real call is in progress.
  static Future<void> clearStaleSessionIfNotInCall() async {
    if (_isOnCallScreen()) return;

    final hasNative = await NativeCallBridge.hasActiveCall();
    final hasFlutter = CallSessionManager.readValidSession() != null;

    if (hasNative || hasFlutter) {
      log('CallRecoveryService: Clearing stale session (not on call screen)');
      await NativeCallBridge.clearCallSession();
      await NativeCallBridge.stopService();
      await CallSessionManager.clear();
      CallSessionHolder.setCachedSession(null);
    }
  }

  /// Listen for native notification actions (e.g., "End Call" button on notification,
  /// or "Return to call" when notification is tapped while app is already in foreground).
  /// When received, triggers the appropriate flow.
  static void startListeningForNativeActions() {
    _nativeActionSub?.cancel();
    NativeCallBridge.startListeningForCallActions();

    _nativeActionSub = NativeCallBridge.callActions.listen((action) {
      log('CallRecoveryService: Received native action: $action');

      if (action == 'end_call') {
        _handleNativeEndCall();
      } else if (action == 'restore_call') {
        // Notification tap while app is in foreground — navigate to call screen
        log('CallRecoveryService: restore_call received — navigating to call screen');
        tryRestoreActiveCall();
      }
    });
  }

  static void stopListeningForNativeActions() {
    _nativeActionSub?.cancel();
    _nativeActionSub = null;
    NativeCallBridge.stopListeningForCallActions();
  }

  /// Handle end-call action from notification.
  static void _handleNativeEndCall() {
    // Try to find and use the active call controller to end gracefully
    try {
      // Import these dynamically to avoid circular deps is not possible in Dart,
      // so we use GetX's isRegistered pattern
      if (Get.currentRoute == AppRoutes.voiceCallScreen || Get.currentRoute == AppRoutes.videoCallScreen) {
        // The controller's onTapEndCall will handle Zego cleanup + socket emit
        // We simulate a user-initiated end call
        final nativeSession = CallSessionHolder.getCachedSessionSync();
        if (nativeSession != null) {
          SocketEmit.emitCallTerminated(
            callerId: nativeSession['callerId'] ?? '',
            receiverId: nativeSession['receiverId'] ?? '',
            callId: nativeSession['callId'] ?? '',
            callType: nativeSession['callType'] ?? '',
            callMode: nativeSession['callMode'] ?? '',
            callerRole: nativeSession['callerRole'] ?? '',
            receiverRole: nativeSession['receiverRole'] ?? '',
            receiverName: nativeSession['receiverName'] ?? '',
            receiverImage: nativeSession['receiverImage'] ?? '',
          );
        }
      }
    } catch (e) {
      log('CallRecoveryService: Error handling native end call: $e');
    }
  }

  /// Check if a call is in progress BEFORE allowing a new call.
  /// This is the Flutter-side guard (native also enforces it).
  static Future<bool> canStartNewCall() async {
    return !(await NativeCallBridge.hasActiveCall());
  }

  static bool _isOnCallScreen() {
    final route = Get.currentRoute;
    return route == AppRoutes.voiceCallScreen ||
        route == AppRoutes.videoCallScreen ||
        route == AppRoutes.incomingCallScreen ||
        route == AppRoutes.outgoingCallScreen ||
        route == AppRoutes.outgoingAudioCallScreen;
  }
}

/// Helper class to access cached session synchronously from Flutter side.
/// This mirrors the NativeCallBridge but for cases where we need sync access.
class CallSessionHolder {
  static Map<String, dynamic>? _cachedSession;

  static void setCachedSession(Map<String, dynamic>? session) {
    _cachedSession = session;
  }

  static Map<String, dynamic>? getCachedSessionSync() {
    return _cachedSession;
  }
}
