import 'dart:async';

import 'package:get/get.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/services/native_call_bridge.dart';
import 'package:talk_in/socket/socket_service.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/api/host_coin_api.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/model/listener_coin_model.dart';
import 'package:talk_in/ui/user_flow/home_screen/api/user_coin_api.dart';
import 'package:talk_in/ui/user_flow/home_screen/model/user_coin_model.dart';
import 'package:talk_in/utils/call_session_manager.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/socket_events.dart';
import 'package:talk_in/utils/socket_params.dart';
import 'package:talk_in/utils/utils.dart';

class SocketEmit {
  /// Ensure socket connection
  static bool _ensureSocketConnected() {
    if (socket == null) {
      Utils.showLog("⚠️ Socket missing, creating socket...");
      SocketService.socketConnect();
      if (socket == null) {
        return false;
      }
    }

    if (socket!.connected != true) {
      Utils.showLog("⚠️ Socket not connected yet, reconnecting...");
      socket!.connect();
    }

    return true;
  }

  /// Wait until socket is actually connected for critical emits.
  static Future<bool> _ensureSocketConnectedForCriticalEmit({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (socket == null) {
      Utils.showLog("⚠️ Socket missing, creating socket...");
      await SocketService.socketConnect();
      if (socket == null) return false;
    }

    if (socket!.connected == true) return true;

    final completer = Completer<bool>();

    socket!.once('connect', (_) {
      if (!completer.isCompleted) completer.complete(true);
    });

    socket!.once('connect_error', (_) {
      if (!completer.isCompleted) completer.complete(false);
    });

    socket!.connect();

    try {
      final connected = await completer.future.timeout(
        timeout,
        onTimeout: () => false,
      );
      return connected || socket?.connected == true;
    } catch (_) {
      return socket?.connected == true;
    }
  }

  /// ================== CHAT ==================

  static void sendMessage(Map<String, dynamic> message) {
    if (!_ensureSocketConnected()) return;

    socket!.emit(SocketEvents.sendMessage, message);
    Utils.showLog("📩 Socket Emit => sendMessage: $message");
  }

  static void onMessageSeen(Map<String, dynamic> data) {
    if (!_ensureSocketConnected()) return;

    socket!.emit(SocketEvents.markMessageSeen, data);
    Utils.showLog("👀 Socket Emit => markMessageSeen: $data");
  }

  /// ================== CALL FLOW ==================

  /// Initiate an outgoing call. Checks native single-call guard first.
  static Future<bool> emitCallOutgoingRinging({
    required String callerId,
    required String receiverId,
    required String callType,
    required String callerRole,
    required String receiverRole,
    required String receiverName,
    required String receiverImage,
    required String callerName,
    required String callerImage,
  }) async {
    // ══ CLEAR STALE SESSION IF NOT IN A REAL CALL ══
    // After app kill + restart, stale native sessions can block new calls.
    // If user is NOT on any call screen, clear any lingering session first.
    try {
      final route = Get.currentRoute;
      final onCallScreen = route == AppRoutes.voiceCallScreen ||
          route == AppRoutes.videoCallScreen ||
          route == AppRoutes.incomingCallScreen ||
          route == AppRoutes.outgoingCallScreen ||
          route == AppRoutes.outgoingAudioCallScreen;

      if (!onCallScreen) {
        final hasStale = await NativeCallBridge.hasActiveCall();
        if (hasStale) {
          Utils.showLog("⚠️ Clearing stale native session before new call");
          await NativeCallBridge.clearCallSession();
          await NativeCallBridge.stopService();
          await CallSessionManager.clear();
        }
      }
    } catch (e) {
      Utils.showLog("⚠️ Error checking for stale session: $e");
    }

    // ══ SINGLE-CALL GUARD ══
    final hasActive = await NativeCallBridge.hasActiveCall();
    if (hasActive) {
      Utils.showLog("⛔ BLOCKED: Cannot start call — native has active call");
      return false;
    }

    if (!_ensureSocketConnected()) return false;

    final data = {
      SocketParams.callerId: callerId,
      SocketParams.receiverId: receiverId,
      SocketParams.callType: callType,
      SocketParams.callerRole: callerRole,
      SocketParams.receiverRole: receiverRole,
      SocketParams.receiverName: receiverName,
      SocketParams.receiverImage: receiverImage,
      SocketParams.callerName: callerName,
      SocketParams.callerImage: callerImage,
    };

    socket!.emit(SocketEvents.callOutgoingRinging, data);
    Utils.showLog("📞 Socket Emit => callOutgoingRinging: $data");
    return true;
  }

  static void emitCallResponseProcessed({
    required String callerId,
    required String receiverId,
    required String callId,
    required bool isAccept,
    required String callType,
    required String callMode,
    required String callerRole,
    required String receiverRole,
    required String receiverName,
    required String receiverImage,
    required String callerName,
    required String callerImage,
  }) {
    if (!isAccept) {
      CallSessionManager.clear();
    }

    if (!_ensureSocketConnected()) return;

    final data = {
      SocketParams.callerId: callerId,
      SocketParams.receiverId: receiverId,
      SocketParams.callId: callId,
      SocketParams.isAccept: isAccept,
      SocketParams.callType: callType,
      SocketParams.callMode: callMode,
      SocketParams.callerRole: callerRole,
      SocketParams.receiverRole: receiverRole,
      SocketParams.receiverName: receiverName,
      SocketParams.receiverImage: receiverImage,
      SocketParams.callerName: callerName,
      SocketParams.callerImage: callerImage,
    };

    socket!.emit(SocketEvents.callResponseProcessed, data);
    Utils.showLog("✅ Socket Emit => callResponseProcessed: $data");
  }

  static void emitCallerCallCut({
    required String callerId,
    required String receiverId,
    required String callId,
    required String callType,
    required String callMode,
    required String callerRole,
    required String receiverRole,
  }) {
    CallSessionManager.clear();

    if (!_ensureSocketConnected()) return;

    final data = {
      SocketParams.callerId: callerId,
      SocketParams.receiverId: receiverId,
      SocketParams.callId: callId,
      SocketParams.callType: callType,
      SocketParams.callMode: callMode,
      SocketParams.callerRole: callerRole,
      SocketParams.receiverRole: receiverRole,
    };

    socket!.emit(SocketEvents.callerCallCut, data);
    Utils.showLog("❌ Socket Emit => callerCallCut: $data");
  }

  static Future<void> emitCallTerminated({
    required String callerId,
    required String receiverId,
    required String callId,
    required String callType,
    required String callMode,
    required String callerRole,
    required String receiverRole,
    required String receiverName,
    required String receiverImage,
  }) async {
    await CallSessionManager.clear();

    final isConnected = await _ensureSocketConnectedForCriticalEmit();
    if (!isConnected) {
      Utils.showLog("⚠️ callTerminated emit skipped: socket not connected");
      return;
    }

    final data = {
      SocketParams.callerId: callerId,
      SocketParams.receiverId: receiverId,
      SocketParams.callId: callId,
      SocketParams.callType: callType,
      SocketParams.callMode: callMode,
      SocketParams.callerRole: callerRole,
      SocketParams.receiverRole: receiverRole,
      SocketParams.receiverName: receiverName,
      SocketParams.receiverImage: receiverImage,
    };

    socket!.emit(SocketEvents.callTerminated, data);
    Utils.showLog("📴 Socket Emit => callTerminated: $data");

    UserCoinModel? userCoinModel = await UserCoinApi.callApi();
    ListenerCoinModel? listenerCoinModel = await HostCoinApi.callApi();

    Database.onSetUserCoin(userCoinModel?.coin.toString() ?? "0");
    Database.onSetListenerCoin(listenerCoinModel?.coin.toString() ?? "0");
  }

  static Future<bool> randomCallRinging({
    required String callerId,
    required String receiverId,
    required String callType,
    required String callerRole,
    required String receiverRole,
    required String receiverName,
    required String receiverImage,
    required String callerName,
    required String callerImage,
  }) async {
    // ══ CLEAR STALE SESSION IF NOT IN A REAL CALL ══
    try {
      final route = Get.currentRoute;
      final onCallScreen = route == AppRoutes.voiceCallScreen ||
          route == AppRoutes.videoCallScreen ||
          route == AppRoutes.incomingCallScreen ||
          route == AppRoutes.outgoingCallScreen ||
          route == AppRoutes.outgoingAudioCallScreen;

      if (!onCallScreen) {
        final hasStale = await NativeCallBridge.hasActiveCall();
        if (hasStale) {
          Utils.showLog("⚠️ Clearing stale native session before random call");
          await NativeCallBridge.clearCallSession();
          await NativeCallBridge.stopService();
          await CallSessionManager.clear();
        }
      }
    } catch (e) {
      Utils.showLog("⚠️ Error checking for stale session: $e");
    }

    // ══ SINGLE-CALL GUARD ══
    final hasActive = await NativeCallBridge.hasActiveCall();
    if (hasActive) {
      Utils.showLog("⛔ BLOCKED: Cannot start random call — native has active call");
      return false;
    }

    if (socket != null && socket!.connected) {
      final data = {
        SocketParams.callerId: callerId,
        SocketParams.receiverId: receiverId,
        SocketParams.callType: callType,
        SocketParams.callerRole: callerRole,
        SocketParams.receiverRole: receiverRole,
        SocketParams.receiverName: receiverName,
        SocketParams.receiverImage: receiverImage,
        SocketParams.callerName: callerName,
        SocketParams.callerImage: callerImage,
      };
      socket!.emit(SocketEvents.randomCallRinging, data);
      Utils.showLog("Socket Emit => randomCallRinging: $data");
      return true;
    } else {
      Utils.showLog("Socket Not Connected!!");
      return false;
    }
  }

  static void callCoinsDeducted({
    required String callerId,
    required String receiverId,
    required String callId,
    required String callType,
    required String callMode,
    required String callerRole,
    required String receiverRole,
  }) {
    if (!_ensureSocketConnected()) return;

    final data = {
      SocketParams.callerId: callerId,
      SocketParams.receiverId: receiverId,
      SocketParams.callId: callId,
      SocketParams.callType: callType,
      SocketParams.callMode: callMode,
      SocketParams.callerRole: callerRole,
      SocketParams.receiverRole: receiverRole,
    };

    socket!.emit(SocketEvents.callCoinsDeducted, data);
    Utils.showLog("💰 Socket Emit => callCoinsDeducted: $data");
  }

  /// ================== LISTENER STATUS ==================

  static void emitListenerAvailable(String listenerId) {
    if (!_ensureSocketConnected()) return;

    socket!.emit(SocketEvents.listenerAvailable, {"listenerId": listenerId});
    Utils.showLog("🟢 listenerAvailable");
  }

  static void emitListenerOnCall(String listenerId) {
    if (!_ensureSocketConnected()) return;

    socket!.emit(SocketEvents.listenerOnCall, {"listenerId": listenerId});
    Utils.showLog("🔴 listenerOnCall");
  }

  static void emitListenerOffline(String listenerId) {
    if (!_ensureSocketConnected()) return;

    socket!.emit(SocketEvents.listenerOffline, {"listenerId": listenerId});
    Utils.showLog("⚫ listenerOffline");
  }
}
