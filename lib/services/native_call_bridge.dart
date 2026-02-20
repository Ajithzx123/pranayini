import 'dart:async';
import 'dart:developer';

import 'package:flutter/services.dart';

/// NativeCallBridge — Flutter's window into native call truth.
///
/// This class communicates with the native [CallSessionHolder] via
/// MethodChannel/EventChannel to:
///   1. Query whether a call is active (getCurrentCall / hasActiveCall)
///   2. Register a call session in native before joining any SDK room
///   3. Block second calls (single-call guard enforced in native)
///   4. Listen for notification actions (e.g., end-call from notification)
///   5. Start/stop the foreground service
///
/// Usage in main():
///   final activeCall = await NativeCallBridge.getCurrentCall();
///   if (activeCall != null) { /* restore call screen */ }
///
/// Usage before starting a call:
///   final allowed = await NativeCallBridge.setCallSession({...});
///   if (!allowed) { /* show "already in call" toast */ return; }
class NativeCallBridge {
  static const _channel = MethodChannel('com.app.pranayini/call_service');
  static const _eventChannel = EventChannel('com.app.pranayini/call_events');

  static StreamSubscription? _eventSubscription;
  static final _callActionController = StreamController<String>.broadcast();

  /// Stream of call actions from native (e.g., "end_call" from notification).
  static Stream<String> get callActions => _callActionController.stream;

  // ──────────────────── QUERY ────────────────────

  /// Returns the active call session from native, or null if no call is active.
  /// This is THE primary method to call on app launch/resume.
  static Future<Map<String, dynamic>?> getCurrentCall() async {
    try {
      final result = await _channel.invokeMethod('getCurrentCall');
      if (result == null) return null;
      return Map<String, dynamic>.from(result as Map);
    } on PlatformException catch (e) {
      log('NativeCallBridge.getCurrentCall error: ${e.message}');
      return null;
    }
  }

  /// Quick boolean check — is there an active call in native?
  static Future<bool> hasActiveCall() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasActiveCall');
      return result ?? false;
    } on PlatformException catch (e) {
      log('NativeCallBridge.hasActiveCall error: ${e.message}');
      return false;
    }
  }

  // ──────────────────── SET SESSION ────────────────────

  /// Register a call session in native. Returns false if another call
  /// is already active (single-call guard).
  ///
  /// Call this BEFORE joining any Zego room.
  static Future<bool> setCallSession(Map<String, dynamic> session) async {
    try {
      final result = await _channel.invokeMethod<bool>('setCallSession', session);
      return result ?? false;
    } on PlatformException catch (e) {
      log('NativeCallBridge.setCallSession error: ${e.message}');
      return false;
    }
  }

  /// Clear the call session in native (without stopping service).
  static Future<void> clearCallSession() async {
    try {
      await _channel.invokeMethod('clearCallSession');
    } on PlatformException catch (e) {
      log('NativeCallBridge.clearCallSession error: ${e.message}');
    }
  }

  // ──────────────────── SERVICE ────────────────────

  /// Start the foreground service. Optionally pass full session data
  /// so native can register it atomically.
  static Future<String> startService({
    required String callerName,
    required bool isVideo,
    Map<String, dynamic>? sessionData,
    String? authToken,
  }) async {
    try {
      final args = <String, dynamic>{
        'callerName': callerName,
        'isVideo': isVideo,
      };
      if (sessionData != null) {
        args.addAll(sessionData);
      }
      // Pass auth token so native can use it for end-call HTTP call
      // when Flutter is dead (e.g. user killed the app).
      if (authToken != null && authToken.isNotEmpty) {
        args['authToken'] = authToken;
      }
      final result = await _channel.invokeMethod<String>('startService', args);
      return result ?? 'Unknown';
    } on PlatformException catch (e) {
      log('NativeCallBridge.startService error: ${e.message}');
      return 'Error';
    }
  }

  /// Stop the foreground service and clear native session.
  static Future<void> stopService() async {
    try {
      await _channel.invokeMethod('stopService');
    } on PlatformException catch (e) {
      log('NativeCallBridge.stopService error: ${e.message}');
    }
  }

  // ──────────────────── AUDIO ────────────────────

  static Future<void> forceSpeakerOn() async {
    try {
      await _channel.invokeMethod('forceSpeakerOn');
    } on PlatformException catch (e) {
      log('NativeCallBridge.forceSpeakerOn error: ${e.message}');
    }
  }

  // ──────────────────── EVENTS ────────────────────

  /// Start listening for native call actions (notification end-call, etc.)
  /// Must be called once, ideally in main() or app init.
  static void startListeningForCallActions() {
    _eventSubscription?.cancel();
    _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          final action = event['action']?.toString();
          if (action != null) {
            log('NativeCallBridge: Received call action: $action');
            _callActionController.add(action);
          }
        }
      },
      onError: (error) {
        log('NativeCallBridge: EventChannel error: $error');
      },
    );
  }

  /// Stop listening (call on app dispose).
  static void stopListeningForCallActions() {
    _eventSubscription?.cancel();
    _eventSubscription = null;
  }
}
