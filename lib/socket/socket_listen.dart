import 'dart:async';
import 'dart:developer';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:get/get.dart';
import 'package:proximity_screen_lock/proximity_screen_lock.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/services/native_call_bridge.dart';
import 'package:talk_in/socket/socket_emit.dart';
import 'package:talk_in/socket/socket_service.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/api/host_coin_api.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/controller/host_home_screen_controller.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/model/listener_coin_model.dart';
import 'package:talk_in/ui/host_flow/host_personal_chat_screen/controller/host_personal_chat_screen_controller.dart';
import 'package:talk_in/ui/host_flow/host_personal_chat_screen/model/host_personal_chat_model.dart';
import 'package:talk_in/ui/user_flow/all_listeners_screen/controller/all_listeners_controller.dart';
import 'package:talk_in/ui/user_flow/call_cut_screen/controller/call_cut_controller.dart';
import 'package:talk_in/ui/user_flow/home_screen/controller/home_screen_controller.dart';
import 'package:talk_in/ui/user_flow/home_screen/api/user_coin_api.dart';
import 'package:talk_in/ui/user_flow/home_screen/model/user_coin_model.dart';
import 'package:talk_in/ui/user_flow/listener_screen/controller/listeners_screen_controller.dart';
import 'package:talk_in/ui/user_flow/personal_chat_screen/controller/personal_chat_screen_controller.dart';
import 'package:talk_in/ui/user_flow/personal_chat_screen/model/personal_chat_model.dart';
import 'package:talk_in/ui/user_flow/random_call_screen/controller/random_call_controller.dart';
import 'package:talk_in/ui/user_flow/search_screen/controller/search_screen_controller.dart';
import 'package:talk_in/ui/user_flow/top_listeners_view_all/controller/top_listeners_view_all_controller.dart';
import 'package:talk_in/ui/user_flow/video_call_screen/controller/video_call_controller.dart';
import 'package:talk_in/ui/user_flow/voice_call_screen/controller/voice_call_controller.dart';
import 'package:talk_in/utils/call_session_manager.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/socket_events.dart';
import 'package:talk_in/utils/socket_params.dart';
import 'package:talk_in/utils/utils.dart';
import 'package:talk_in/custom/ringtone/ringtone_method.dart';
import 'package:talk_in/ui/user_flow/incoming_call_screen/controller/incoming_call_controller.dart';

class SocketListen {
  static final Map<String, String> _latestMessageIdPerChat = {};
  static Timer? _seenEmitTimer;

  static void registerListeners() {
    if (socket == null) return;

    // ✅ Register listeners in a reusable function
    void _doRegister([dynamic _]) {
      Utils.showLog("Socket connected, registering listeners...");

      // ✅ Remove old listeners first to prevent duplicates on reconnection
      socket?.off(SocketEvents.sendMessage);
      socket?.off(SocketEvents.markMessageSeen);
      socket?.off(SocketEvents.listenerStatusUpdate);
      socket?.off(SocketEvents.callOutgoingRinging);
      socket?.off(SocketEvents.outGoingCall);
      socket?.off(SocketEvents.incomingCall);
      socket?.off(SocketEvents.callResponseProcessed);
      socket?.off(SocketEvents.callDeclined);
      socket?.off(SocketEvents.callAnswered);
      socket?.off(SocketEvents.callTimedOut);
      socket?.off(SocketEvents.callEnded);
      socket?.off(SocketEvents.callerCallCut);
      socket?.off(SocketEvents.callTerminated);
      socket?.off(SocketEvents.randomCallRinging);
      socket?.off(SocketEvents.notEnoughCoins);
      socket?.off(SocketEvents.callCoinsDeducted);
      socket?.off(SocketEvents.callCutData);

      // ✅ Register fresh listeners
      socket?.on(SocketEvents.sendMessage, handleSendMessage);
      socket?.on(SocketEvents.markMessageSeen, handleMarkMessageSeen);
      socket?.on(SocketEvents.listenerStatusUpdate, handleListenerStatusUpdate);

      socket?.on(SocketEvents.callOutgoingRinging, handleCallOutgoingRinging);
      socket?.on(SocketEvents.outGoingCall, handleOutGoingCall);
      socket?.on(SocketEvents.incomingCall, handleIncomingCall);

      socket?.on(SocketEvents.callResponseProcessed, handleCallResponseProcessed);
      socket?.on(SocketEvents.callDeclined, handleCallDeclined);
      socket?.on(SocketEvents.callAnswered, handleCallAnswered);
      socket?.on(SocketEvents.callTimedOut, handleCallTimedOut);
      socket?.on(SocketEvents.callEnded, handleCallEnded);
      socket?.on(SocketEvents.callerCallCut, handleCallRejected);
      socket?.on(SocketEvents.callTerminated, handleCallTerminated);
      socket?.on(SocketEvents.randomCallRinging, handleRandomCallRinging);
      socket?.on(SocketEvents.notEnoughCoins, handleNotEnoughCoins);
      socket?.on(SocketEvents.callCoinsDeducted, handleCallCoinsDeducted);
      socket?.on(SocketEvents.callCutData, handleCallCutData);
    }

    // ✅ If socket is already connected, register immediately
    if (socket!.connected) {
      _doRegister();
    } else {
      socket?.once("connect", _doRegister);
    }

    // ✅ Handle reconnections — re-emit join and re-register listeners
    socket?.io.on('reconnect', (_) {
      Utils.showLog("Socket Reconnected - Re-registering listeners...");
      if (Database.loginUserId.isNotEmpty) {
        socket?.emit("join", Database.loginUserId);
      }
      _doRegister();
    });
  }

  static void handleSendMessage(dynamic message) {
    Utils.showLog("Received messageDispatched: $message");

    try {
      final Map<String, dynamic> data = message['data'];
      final String chatTopicId = data['chatTopicId'] ?? '';

      if (Get.isRegistered<HostPersonalChatScreenController>()) {
        final hostController = Get.find<HostPersonalChatScreenController>();
        if (chatTopicId == hostController.chatTopicId) {
          final newMsg = ListenerChat.fromJson(data);

          if (data["senderId"] == Database.fetchListenerProfileModel?.data?.id && data['messageType'] == 3) {
            hostController.oldChatListener.removeAt(0);
          }

          hostController.isLoadingAudio = false;
          hostController.update([Constant.idGetOldChat]);

          // hostController.oldChatListener.insert(0, newMsg);
          // Try to find and replace the optimistic message
          final index = hostController.oldChatListener.indexWhere((msg) =>
                  msg.senderId == Database.loginUserId &&
                  msg.message == newMsg.message &&
                  msg.id?.length == 13 // temporary ID is a timestamp
              );

          if (index != -1) {
            hostController.oldChatListener[index] = newMsg;
          } else {
            hostController.oldChatListener.insert(0, newMsg);
          }

          hostController.onScrollDown();
          hostController.update([Constant.idGetOldChat]);

          if (Get.currentRoute == AppRoutes.hostPersonalChatScreen || Get.currentRoute == AppRoutes.personalChatScreen) {
            final String messageId = message['messageId']; // ✅ Extract messageId

            if (data["senderId"] != Database.fetchListenerProfileModel?.data?.id &&
                data['receiverId'] == Database.fetchListenerProfileModel?.data?.id) {
              // Future.delayed(const Duration(seconds: 1), () {
              //   Utils.showLog("Message seen event");
              //   SocketEmit.onMessageSeen({
              //     SocketParams.messageId: messageId,
              //     SocketParams.senderId: data["senderId"],
              //   });
              // });

              _latestMessageIdPerChat[chatTopicId] = messageId;

// Cancel previous timer if running
              _seenEmitTimer?.cancel();

// Start a new short timer to emit only once after all messages received
              _seenEmitTimer = Timer(const Duration(milliseconds: 500), () {
                final latestMsgId = _latestMessageIdPerChat[chatTopicId];
                if (latestMsgId != null) {
                  Utils.showLog("🔥 Emitting seen for last messageId: $latestMsgId");

                  SocketEmit.onMessageSeen({
                    SocketParams.messageId: latestMsgId,
                    SocketParams.senderId: data["senderId"],
                  });

                  _latestMessageIdPerChat.remove(chatTopicId); // Clear after use
                }
              });
            } else {
              Utils.showLog("Message not for current user");
            }
          }
          return;
        }
      }

      if (Get.isRegistered<PersonalChatScreenController>()) {
        final userController = Get.find<PersonalChatScreenController>();
        if (chatTopicId == userController.chatTopicId) {
          final newMsg = PersonalChat.fromJson(data);

          if (data["senderId"] == Database.loginUserId && data['messageType'] == 3) {
            userController.oldChat.removeAt(0);
          }

          userController.isLoadingAudio = false;
          userController.update([Constant.idGetOldChat]);

          // userController.oldChat.insert(0, newMsg);

          // Try to find and replace the optimistic message
          final index = userController.oldChat.indexWhere((msg) =>
                  msg.senderId == Database.loginUserId &&
                  msg.message == newMsg.message &&
                  msg.id?.length == 13 // temporary ID is a timestamp
              );

          if (index != -1) {
            userController.oldChat[index] = newMsg;
          } else {
            userController.oldChat.insert(0, newMsg);
          }

          userController.onScrollDown();
          userController.update([Constant.idGetOldChat]);

          if (Get.currentRoute == AppRoutes.hostPersonalChatScreen || Get.currentRoute == AppRoutes.personalChatScreen) {
            final String messageId = message['messageId']; // ✅ Extract messageId

            if (data["senderId"] != Database.fetchLoginUserProfileModel?.user?.id &&
                data['receiverId'] == Database.fetchLoginUserProfileModel?.user?.id) {
              // Future.delayed(const Duration(seconds: 1), () {
              //   SocketEmit.onMessageSeen({
              //     SocketParams.messageId: messageId,
              //     SocketParams.senderId: data["senderId"],
              //   });
              // });

              _latestMessageIdPerChat[chatTopicId] = messageId;

// Cancel previous timer if running
              _seenEmitTimer?.cancel();

// Start a new short timer to emit only once after all messages received
              _seenEmitTimer = Timer(const Duration(milliseconds: 500), () {
                final latestMsgId = _latestMessageIdPerChat[chatTopicId];
                if (latestMsgId != null) {
                  Utils.showLog("🔥 Emitting seen for last messageId: $latestMsgId");

                  SocketEmit.onMessageSeen({
                    SocketParams.messageId: latestMsgId,
                    SocketParams.senderId: data["senderId"],
                  });

                  _latestMessageIdPerChat.remove(chatTopicId); // Clear after use
                }
              });
            } else {
              Utils.showLog("Message not for current user");
            }
          }

          return;
        }
      }

      Utils.showLog(" Message not for current chat topic");
    } catch (e) {
      Utils.showLog(" Error parsing socket message: $e");
    }
  }

  static void handleMarkMessageSeen(dynamic data) {
    Utils.showLog("Received markMessageSeen: $data");
/*
    if (Get.isRegistered<HostPersonalChatScreenController>()) {
      final hostController = Get.find<HostPersonalChatScreenController>();
      Utils.showLog("hostController.isMsgSeen111: ${hostController.isMsgSeen}");
      hostController.isMsgSeen = true;
      Utils.showLog("hostController.isMsgSeen222: ${hostController.isMsgSeen}");

      hostController.update();
      Utils.showLog("hostController.isMsgSeen33: ${hostController.isMsgSeen}");
    }
    if (Get.isRegistered<PersonalChatScreenController>()) {
      final Controller = Get.find<PersonalChatScreenController>();
      Utils.showLog("hostController.isMsgSeen111: ${Controller.isMsgSeen}");
      Controller.isMsgSeen = true;
      Utils.showLog("hostController.isMsgSeen222: ${Controller.isMsgSeen}");

      Controller.update();
      Utils.showLog("hostController.isMsgSeen33: ${Controller.isMsgSeen}");
    }
*/
  }

  static void handleListenerStatusUpdate(dynamic data) {
    Utils.showLog("Socket Listen => listenerStatusUpdate event: $data");

    var hasUpdatedAnyActiveList = false;

    if (Get.isRegistered<HomeScreenController>()) {
      hasUpdatedAnyActiveList = Get.find<HomeScreenController>().applyListenerStatusUpdate(data) || hasUpdatedAnyActiveList;
    }
    if (Get.isRegistered<AllListenersController>()) {
      hasUpdatedAnyActiveList = Get.find<AllListenersController>().applyListenerStatusUpdate(data) || hasUpdatedAnyActiveList;
    }
    if (Get.isRegistered<TopListenersViewAllController>()) {
      hasUpdatedAnyActiveList = Get.find<TopListenersViewAllController>().applyListenerStatusUpdate(data) || hasUpdatedAnyActiveList;
    }
    if (Get.isRegistered<RandomCallController>()) {
      hasUpdatedAnyActiveList = Get.find<RandomCallController>().applyListenerStatusUpdate(data) || hasUpdatedAnyActiveList;
    }
    if (Get.isRegistered<SearchScreenController>()) {
      hasUpdatedAnyActiveList = Get.find<SearchScreenController>().applyListenerStatusUpdate(data) || hasUpdatedAnyActiveList;
    }
    if (Get.isRegistered<ListenersScreenController>()) {
      hasUpdatedAnyActiveList = Get.find<ListenersScreenController>().applyListenerStatusUpdate(data) || hasUpdatedAnyActiveList;
    }

    if (!hasUpdatedAnyActiveList) {
      Utils.showLog("listenerStatusUpdate received, but no matching listener found in active user lists.");
    }
  }

  // static void handleMarkMessageSeen(dynamic data) {
  //   Utils.showLog("Received markMessageSeen: $data");
  //
  //   try {
  //     final parsed = jsonDecode(data);
  //     final messageId = parsed['messageId'];
  //
  //     if (Get.isRegistered<PersonalChatScreenController>()) {
  //       final controller = Get.find<PersonalChatScreenController>();
  //
  //       for (var msg in controller.oldChat) {
  //         if (msg.senderId == Database.loginUserId) {
  //           msg.isRead = true;
  //         }
  //       }
  //
  //       controller.update([Constant.idGetOldChat]);
  //     }
  //   } catch (e) {
  //     Utils.showLog("Error in markMessageSeen handler: $e");
  //   }
  // }

  /// when caller call then caller this event listen
  static Future<void> handleOutGoingCall(dynamic data) async {
    Utils.showLog("Socket Listen => callEstablished event: $data");

    // ══ CLEAR STALE SESSION FIRST: After app kill, stale sessions may linger ══
    if (!_isOnCallScreen()) {
      // We're not on a call screen but native thinks a call is active
      // → this is a stale session from a previous killed call. Clear it.
      final hasStale = await NativeCallBridge.hasActiveCall();
      if (hasStale) {
        Utils.showLog("Clearing stale native session before outgoing call");
        await NativeCallBridge.clearCallSession();
        await NativeCallBridge.stopService();
        await CallSessionManager.clear();
      }
    } else {
      // We ARE on a call screen — genuine single-call guard
      final hasActive = await NativeCallBridge.hasActiveCall();
      if (hasActive) {
        Utils.showLog("BLOCKED outgoing call — native has active call");
        return;
      }
    }

    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final callId = map['callId']?.toString();

      if (CallSessionManager.hasConnectedSessionForCallId(callId)) {
        Utils.showLog("Ignoring callEstablished because connected session already exists for callId=$callId");
        return;
      }

      CallSessionManager.saveOutgoing(map);

      // Register outgoing session in native
      await NativeCallBridge.setCallSession({
        ...map,
        'stage': 'outgoing',
        'route': data['callType'] == 'audio' ? AppRoutes.outgoingAudioCallScreen : AppRoutes.outgoingCallScreen,
      });
    }

    if (Get.currentRoute == AppRoutes.outgoingCallScreen ||
        Get.currentRoute == AppRoutes.outgoingAudioCallScreen ||
        Get.currentRoute == AppRoutes.incomingCallScreen) {
      Get.back();
    }

    if (data['callType'] == "audio") {
      Get.toNamed(AppRoutes.outgoingAudioCallScreen, arguments: data);
    } else {
      Get.toNamed(AppRoutes.outgoingCallScreen, arguments: data);
    }
  }

  /// when caller call then receiver this event listen
  static Future<void> handleIncomingCall(dynamic data) async {
    Utils.showLog("Socket Listen => incomingCall event: $data");

    // ══ CLEAR STALE SESSION IF NOT IN CALL ══
    if (!_isOnCallScreen()) {
      final hasStale = await NativeCallBridge.hasActiveCall();
      if (hasStale) {
        Utils.showLog("Clearing stale native session before incoming call");
        await NativeCallBridge.clearCallSession();
        await NativeCallBridge.stopService();
        await CallSessionManager.clear();
      }
    }

    // ══ SINGLE-CALL GUARD: Check native before accepting incoming ══
    final hasActive = await NativeCallBridge.hasActiveCall();
    if (hasActive) {
      Utils.showLog("BLOCKED incoming call — native has active call");
      // Auto-decline: we're already in a call
      if (data is Map) {
        SocketEmit.emitCallResponseProcessed(
          callerId: data['callerId']?.toString() ?? '',
          receiverId: data['receiverId']?.toString() ?? '',
          callId: data['callId']?.toString() ?? '',
          isAccept: false,
          callType: data['callType']?.toString() ?? 'audio',
          callMode: data['callMode']?.toString() ?? 'private',
          callerRole: data['callerRole']?.toString() ?? '',
          receiverRole: data['receiverRole']?.toString() ?? '',
          receiverName: data['receiverName']?.toString() ?? '',
          receiverImage: data['receiverImage']?.toString() ?? '',
          callerName: data['callerfullName']?.toString() ?? '',
          callerImage: data['callerImage']?.toString() ?? '',
        );
      }
      return;
    }

    final callType = data['callType'] ?? 'audio';
    final bool isVideo = (callType == 'video');

    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final callId = map['callId']?.toString();

      if (CallSessionManager.hasConnectedSessionForCallId(callId)) {
        Utils.showLog("Ignoring incomingCall because connected session already exists for callId=$callId");
        return;
      }

      await CallSessionManager.saveIncoming(map);
    }

    // Pass call type to RingtoneService for correct speaker routing
    RingtoneService.playRingtone(isVideoCall: isVideo);

    Get.toNamed(AppRoutes.incomingCallScreen, arguments: data);
  }

  /// If any error like busy, caller or receiver not found then listen always in callOutgoingRinging event
  static void handleCallOutgoingRinging(dynamic data) {
    Utils.showLog("Socket Listen => callOutgoingRinging (error or status): $data");
    // Get.back();
    Utils.showToast(Get.context!, data['message']);
  }

  /// receiver call cut listen this event
  static void handleCallDeclined(dynamic data) {
    Utils.showLog("Socket Listen => callDeclined event: $data");
    CallSessionManager.clear();
    NativeCallBridge.clearCallSession();
    NativeCallBridge.stopService(); // ✅ Also stop the foreground service
    _deactivateProximityLock();

    // ✅ Stop ringtone in case it's still playing
    try {
      RingtoneService.stopRingtone();
    } catch (_) {}

    // ✅ Stop IncomingCallController audio if still active
    if (Get.isRegistered<IncomingCallController>()) {
      try {
        final incomingCtrl = Get.find<IncomingCallController>();
        incomingCtrl.onPauseAudio();
        incomingCtrl.vibrationTimer?.cancel();
        incomingCtrl.ringingTimer?.cancel();
      } catch (_) {}
    }

    if (Get.currentRoute == AppRoutes.outgoingCallScreen ||
        Get.currentRoute == AppRoutes.incomingCallScreen ||
        Get.currentRoute == AppRoutes.outgoingAudioCallScreen) {
      log(" <<<<<<<<<<<<<<<<<<<<<<<<< ${Get.currentRoute}");
      Get.back();
    }
  }

  /// caller call and receiver call answer then this event listen
  static Future<void> handleCallAnswered(dynamic data) async {
    await AwesomeNotifications().cancelNotificationsByChannelKey('call_channel');
    Utils.showLog("Socket Listen => callAnswered event: $data");

    // ✅ Stop ALL ringtone sources immediately
    try {
      RingtoneService.stopRingtone();
    } catch (e) {
      Utils.showLog("Error stopping RingtoneService: $e");
    }
    try {
      FlutterRingtonePlayer().stop();
    } catch (e) {
      Utils.showLog("Error stopping FlutterRingtonePlayer: $e");
    }

    // ✅ Stop IncomingCallController audio/vibration if still active
    if (Get.isRegistered<IncomingCallController>()) {
      try {
        final incomingCtrl = Get.find<IncomingCallController>();
        await incomingCtrl.onPauseAudio();
        incomingCtrl.vibrationTimer?.cancel();
        incomingCtrl.ringingTimer?.cancel();
        incomingCtrl.isCallResponse = true;
      } catch (e) {
        Utils.showLog("Error stopping IncomingCallController audio: $e");
      }
    }

    // ══ CLEAR STALE SESSION BEFORE SETTING NEW ONE ══
    // After app kill + restart, a stale native session may linger
    // and block new calls. Force-clear it before registering this call.
    await NativeCallBridge.clearCallSession();
    await NativeCallBridge.stopService();

    // ══ SINGLE-CALL GUARD: Register in native before proceeding ══
    final sessionData = <String, dynamic>{
      'callId': data['callId']?.toString() ?? '',
      'callerId': data['callerId']?.toString() ?? '',
      'receiverId': data['receiverId']?.toString() ?? '',
      'callerfullName': data['callerfullName']?.toString() ?? '',
      'callerImage': data['callerImage']?.toString() ?? '',
      'receiverName': data['receiverName']?.toString() ?? '',
      'receiverImage': data['receiverImage']?.toString() ?? '',
      'callType': data['callType']?.toString() ?? 'audio',
      'callMode': data['callMode']?.toString() ?? 'private',
      'callerRole': data['callerRole']?.toString() ?? '',
      'receiverRole': data['receiverRole']?.toString() ?? '',
      'stage': 'connected',
      'route': data['callType'] == 'audio' ? AppRoutes.voiceCallScreen : AppRoutes.videoCallScreen,
    };

    final allowed = await NativeCallBridge.setCallSession(sessionData);
    if (!allowed) {
      Utils.showLog("BLOCKED: Native rejected call session — another call active");
      return;
    }

    // ✅ Check current route to determine navigation strategy
    final currentRoute = Get.currentRoute;
    final targetRoute = data['callType'] == 'audio' ? AppRoutes.voiceCallScreen : AppRoutes.videoCallScreen;

    Utils.showLog("📍 handleCallAnswered: currentRoute=$currentRoute, targetRoute=$targetRoute");

    // ✅ If already on the target call screen, skip navigation (receiver already navigated via onCallAccept)
    if (currentRoute == targetRoute) {
      Utils.showLog("✅ Already on $targetRoute — skipping duplicate navigation");
      return;
    }

    // ✅ If on outgoing or incoming screen, close it first
    if (currentRoute == AppRoutes.outgoingCallScreen ||
        currentRoute == AppRoutes.outgoingAudioCallScreen ||
        currentRoute == AppRoutes.incomingCallScreen) {
      Utils.showLog("🔙 Closing $currentRoute before navigating to $targetRoute");
      Get.back();
    }

    Utils.showLog("🚀 Navigating to $targetRoute");

    if (data['callType'] == "audio") {
      // ✅ Emit listener status for audio calls too
      if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
        final listenerId = Database.fetchListenerProfileModel?.data?.id?.toString();
        if (listenerId != null) {
          SocketEmit.emitListenerOnCall(listenerId);
        }
      }

      final voiceArguments = {
        "callerId": data['callerId'],
        "receiverId": data['receiverId'],
        "callType": data['callType'],
        "callerRole": data['callerRole'],
        "receiverRole": data['receiverRole'],
        "callId": data['callId'],
        "receiverName": data['receiverName'],
        "callerfullName": data['callerfullName'],
        "receiverImage": data['receiverImage'],
        "callerImage": data['callerImage'],
        "isAccept": data['isAccept'],
        "callMode": data['callMode'],
      };

      await CallSessionManager.saveConnected(
        route: AppRoutes.voiceCallScreen,
        arguments: voiceArguments,
      );

      Get.toNamed(AppRoutes.voiceCallScreen, arguments: voiceArguments);
    } else {
      if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
        final listenerId = Database.fetchListenerProfileModel?.data?.id?.toString();

        if (listenerId != null) {
          SocketEmit.emitListenerOnCall(listenerId);
        }
      }

      if (data is Map) {
        await CallSessionManager.saveConnected(
          route: AppRoutes.videoCallScreen,
          arguments: Map<String, dynamic>.from(data),
        );
      }
      Get.toNamed(AppRoutes.videoCallScreen, arguments: data);
    }
  }

  /// when caller call then Invalid caller, receiver, or call history then listen this event
  static void handleCallResponseProcessed(dynamic data) {
    Utils.showLog("Socket Listen => callResponseProcessed event: $data");
    Utils.showToast(Get.context!, data['message']);
  }

  /// if callId not match then listen also in callTimedOut ( to receiver )
  static void handleCallTimedOut(dynamic data) {
    Utils.showLog("Socket Listen => callTimedOut event: $data");
    CallSessionManager.clear();
    NativeCallBridge.clearCallSession(); // ✅ Clear native session
    NativeCallBridge.stopService(); // ✅ Stop foreground service
    _deactivateProximityLock();

    // ✅ Stop ringtone in case it's still playing
    try {
      RingtoneService.stopRingtone();
    } catch (_) {}

    // ✅ Stop IncomingCallController audio if still active
    if (Get.isRegistered<IncomingCallController>()) {
      try {
        final incomingCtrl = Get.find<IncomingCallController>();
        incomingCtrl.onPauseAudio();
        incomingCtrl.vibrationTimer?.cancel();
        incomingCtrl.ringingTimer?.cancel();
      } catch (_) {}
    }

    // ✅ Handle both video and voice call timeout cleanup
    if (Get.isRegistered<VideoCallController>()) {
      final videoCallController = Get.find<VideoCallController>();

      SocketEmit.emitCallTerminated(
        callerId: videoCallController.callerId.toString(),
        receiverId: videoCallController.receiverId.toString(),
        callId: videoCallController.callId.toString(),
        callType: videoCallController.callType.toString(),
        callMode: videoCallController.callMode.toString(),
        callerRole: videoCallController.callerRole.toString(),
        receiverRole: videoCallController.receiverRole.toString(),
        receiverName: videoCallController.receiverName.toString(),
        receiverImage: videoCallController.receiverImage.toString(),
      );

      if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
        final listenerId = Database.fetchListenerProfileModel?.data?.id?.toString();

        if (listenerId != null) {
          SocketEmit.emitListenerAvailable(listenerId);
        }
      }
    }

    // ✅ Also handle voice call timeout
    if (Get.isRegistered<VoiceCallController>()) {
      final voiceCallController = Get.find<VoiceCallController>();

      SocketEmit.emitCallTerminated(
        callerId: voiceCallController.callerId.toString(),
        receiverId: voiceCallController.receiverId.toString(),
        callId: voiceCallController.callId.toString(),
        callType: voiceCallController.callType.toString(),
        callMode: voiceCallController.callMode.toString(),
        callerRole: voiceCallController.callerRole.toString(),
        receiverRole: voiceCallController.receiverRole.toString(),
        receiverName: voiceCallController.receiverName.toString(),
        receiverImage: voiceCallController.receiverImage.toString(),
      );

      if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
        final listenerId = Database.fetchListenerProfileModel?.data?.id?.toString();

        if (listenerId != null) {
          SocketEmit.emitListenerAvailable(listenerId);
        }
      }
    }
  }

  static Future<void> _closeActiveCallScreensIfAny() async {
    if (Get.currentRoute == AppRoutes.videoCallScreen) {
      if (Get.isRegistered<VideoCallController>()) {
        await Get.find<VideoCallController>().clearCallData();
      }
      if (Get.currentRoute == AppRoutes.videoCallScreen) {
        Get.back();
      }
      return;
    }

    if (Get.currentRoute == AppRoutes.voiceCallScreen) {
      if (Get.isRegistered<VoiceCallController>()) {
        await Get.find<VoiceCallController>().clearCallData();
      }
      if (Get.currentRoute == AppRoutes.voiceCallScreen) {
        Get.back();
      }
      return;
    }

    if (Get.currentRoute == AppRoutes.incomingCallScreen ||
        Get.currentRoute == AppRoutes.outgoingCallScreen ||
        Get.currentRoute == AppRoutes.outgoingAudioCallScreen) {
      Get.back();
    }
  }

  /// when caller cut call then this event listen
  static Future<void> handleCallEnded(dynamic data) async {
    Utils.showLog("Socket Listen => callEnded event: $data");
    await CallSessionManager.clear();
    await NativeCallBridge.clearCallSession();
    await NativeCallBridge.stopService(); // ✅ Stop foreground service
    await _deactivateProximityLock();
    await _closeActiveCallScreensIfAny();
  }

  /// if Invalid caller, receiver, or call history then listen also in callRejected event
  static Future<void> handleCallRejected(dynamic data) async {
    Utils.showLog("Socket Listen => callRejected event: $data");
    await CallSessionManager.clear();
    await NativeCallBridge.clearCallSession();
    await NativeCallBridge.stopService(); // ✅ Stop foreground service
    await _deactivateProximityLock();
    await _closeActiveCallScreensIfAny();
  }

  /// both join call and then cut call this event listen
  // static Future<void> handleCallTerminated(dynamic data) async {
  //   UserCoinModel? userCoinModel;
  //   ListenerCoinModel? listenerCoinModel;
  //   Utils.showLog("Socket Listen => callTerminated event: $data");
  //
  //   final callerRole = data['callerRole'];
  //   final callMode = data['callMode'];
  //   if (Database.fetchLoginUserProfileModel?.user?.isListener == false && callMode == "random") {
  //     // Get.close(2);
  //     if (Get.currentRoute == AppRoutes.videoCallScreen || Get.currentRoute == AppRoutes.voiceCallScreen) {
  //       StreamSubscription<bool>? subsProximity;
  //
  //       await ProximityScreenLock.setActive(false);
  //       // Subscribe to proximity states
  //       subsProximity = ProximityScreenLock.proximityStates.listen((objectDetected) {
  //         log("call cut screen controller Proximity event (even though disabled): $objectDetected   $subsProximity");
  //       });
  //
  //       Get.back();
  //     }
  //
  //     log("is listener ${Database.fetchLoginUserProfileModel?.user?.isListener}");
  //     log("call mode  $callMode");
  //   } else {
  //     if (Get.currentRoute == AppRoutes.videoCallScreen || Get.currentRoute == AppRoutes.voiceCallScreen) {
  //       Get.back();
  //     }
  //   }
  //   if (Database.fetchLoginUserProfileModel?.user?.isListener == false && callerRole == "user") {
  //     Get.toNamed(AppRoutes.callCutScreen, arguments: data);
  //   }
  //
  //   userCoinModel = await UserCoinApi.callApi();
  //   Database.onSetUserCoin(userCoinModel?.coin.toString() ?? "0");
  //
  //   if (Get.isRegistered<HostHomeScreenController>()) {
  //     final hostHomeScreenController = Get.find<HostHomeScreenController>();
  //
  //     hostHomeScreenController.isCoinLoading = true;
  //     hostHomeScreenController.update([Constant.idCoinUpdate]);
  //     listenerCoinModel = await HostCoinApi.callApi();
  //     Database.onSetListenerCoin(listenerCoinModel!.coin.toString());
  //     hostHomeScreenController.isCoinLoading = false;
  //     hostHomeScreenController.update([Constant.idCoinUpdate]);
  //   }
  // }

  static Future<void> handleCallTerminated(dynamic data) async {
    UserCoinModel? userCoinModel;
    ListenerCoinModel? listenerCoinModel;
    Utils.showLog("Socket Listen => callTerminated event: $data");
    await CallSessionManager.clear();
    await NativeCallBridge.clearCallSession(); // Clear native session
    await _deactivateProximityLock();

    VoiceCallController? controller;
    if (Get.isRegistered<VoiceCallController>()) {
      controller = Get.find<VoiceCallController>();
    }
    final callerRole = data['callerRole'];
    final callMode = data['callMode'];

    // ✅ First, properly cleanup proximity sensor and screen lock
    try {
      // ✅ Force screen to turn ON if it was locked by proximity
      controller?.isProximitySupported = false;
      controller?.isObjectNear = false;
      controller?.userEnabledSpeaker = false;
      log("✅ Proximity sensor deactivated and screen unlocked  userEnabledSpeaker = ${controller?.userEnabledSpeaker} isObjectNear = ${controller?.isObjectNear} isProximitySupported = ${controller?.isProximitySupported}");
    } catch (e) {
      log("❌ Error deactivating proximity sensor: $e");
    }

    try {
      if (Database.fetchLoginUserProfileModel?.user?.isListener == false && callMode == "random") {
        if (Get.currentRoute == AppRoutes.videoCallScreen) {
          if (Get.isRegistered<VideoCallController>()) {
            await Get.find<VideoCallController>().clearCallData();
          }
          Get.back();
        } else if (Get.currentRoute == AppRoutes.voiceCallScreen) {
          if (Get.isRegistered<VoiceCallController>()) {
            await Get.find<VoiceCallController>().clearCallData();
          }
          Get.back();
        }

        log("is listener ${Database.fetchLoginUserProfileModel?.user?.isListener}");
        log("call mode  $callMode");
      } else {
        if (Get.currentRoute == AppRoutes.videoCallScreen) {
          if (Get.isRegistered<VideoCallController>()) {
            await Get.find<VideoCallController>().clearCallData();
          }
          Get.back();
        } else if (Get.currentRoute == AppRoutes.voiceCallScreen) {
          if (Get.isRegistered<VoiceCallController>()) {
            await Get.find<VoiceCallController>().clearCallData();
          }
          Get.back();
        }
      }
    } catch (e) {
      log("Error during call termination cleanup: $e");
      // Ensure we go back even if cleanup fails
      if (Get.currentRoute == AppRoutes.videoCallScreen || Get.currentRoute == AppRoutes.voiceCallScreen) {
        Get.back();
      }
    }

    if (Database.fetchLoginUserProfileModel?.user?.isListener == false && callerRole == "user") {
      Get.toNamed(AppRoutes.callCutScreen, arguments: data);
    }

    userCoinModel = await UserCoinApi.callApi();
    Database.onSetUserCoin(userCoinModel?.coin.toString() ?? "0");

    if (Get.isRegistered<HostHomeScreenController>()) {
      final hostHomeScreenController = Get.find<HostHomeScreenController>();

      hostHomeScreenController.isCoinLoading = true;
      hostHomeScreenController.update([Constant.idCoinUpdate]);
      listenerCoinModel = await HostCoinApi.callApi();
      Database.onSetListenerCoin(listenerCoinModel!.coin.toString());
      hostHomeScreenController.isCoinLoading = false;
      hostHomeScreenController.update([Constant.idCoinUpdate]);
    }

    if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
      final listenerId = Database.fetchListenerProfileModel?.data?.id?.toString();

      if (listenerId != null) {
        SocketEmit.emitListenerAvailable(listenerId);
      }
    }
  }

  /// random call If any error like busy, caller or receiver not found then listen always in incomingRingingStarted event
  static void handleRandomCallRinging(dynamic data) {
    Utils.showLog("Socket Listen => random call incomingRingingStarted (error or status): $data");
    Utils.showToast(Get.context!, data['message']);
  }

  static void handleNotEnoughCoins(dynamic data) {
    Utils.showLog("Socket Listen => handleNotEnoughCoins: $data");
    CallSessionManager.clear();
    NativeCallBridge.clearCallSession();
    NativeCallBridge.stopService(); // ✅ Also stop the foreground service
    _deactivateProximityLock();
    if (Get.isRegistered<VideoCallController>()) {
      final videoCallController = Get.find<VideoCallController>();

      SocketEmit.emitCallTerminated(
        callerId: videoCallController.callerId.toString(),
        receiverId: videoCallController.receiverId.toString(),
        callId: videoCallController.callId.toString(),
        callType: videoCallController.callType.toString(),
        callMode: videoCallController.callMode.toString(),
        callerRole: videoCallController.callerRole.toString(),
        receiverRole: videoCallController.receiverRole.toString(),
        receiverName: videoCallController.receiverName.toString(),
        receiverImage: videoCallController.receiverImage.toString(),
      );
    }
    if (Get.isRegistered<VoiceCallController>()) {
      final voiceCallController = Get.find<VoiceCallController>();

      SocketEmit.emitCallTerminated(
        callerId: voiceCallController.callerId.toString(),
        receiverId: voiceCallController.receiverId.toString(),
        callId: voiceCallController.callId.toString(),
        callType: voiceCallController.callType.toString(),
        callMode: voiceCallController.callMode.toString(),
        callerRole: voiceCallController.callerRole.toString(),
        receiverRole: voiceCallController.receiverRole.toString(),
        receiverName: voiceCallController.receiverName.toString(),
        receiverImage: voiceCallController.receiverImage.toString(),
      );
    }
    Utils.showToast(Get.context!, data);
  }

  /// if Invalid callerRole or receiverRole  or Caller, Receiver, or CallHistory not found then listen also in coinDeductionError
  static void handleCallCoinsDeducted(dynamic data) {
    Utils.showLog("Socket Listen => callCoinsDeducted: $data");
    Utils.showToast(Get.context!, data['message']);
    if (Get.isRegistered<VideoCallController>()) {
      final videoCallController = Get.find<VideoCallController>();

      SocketEmit.emitCallTerminated(
        callerId: videoCallController.callerId.toString(),
        receiverId: videoCallController.receiverId.toString(),
        callId: videoCallController.callId.toString(),
        callType: videoCallController.callType.toString(),
        callMode: videoCallController.callMode.toString(),
        callerRole: videoCallController.callerRole.toString(),
        receiverRole: videoCallController.receiverRole.toString(),
        receiverName: videoCallController.receiverName.toString(),
        receiverImage: videoCallController.receiverImage.toString(),
      );
    }
  }

  static Future<void> _deactivateProximityLock() async {
    try {
      await ProximityScreenLock.setActive(false);

      if (Get.isRegistered<VoiceCallController>()) {
        final voiceController = Get.find<VoiceCallController>();
        await voiceController.subsProximity?.cancel();
        voiceController.subsProximity = null;
        voiceController.isProximitySupported = false;
        voiceController.isObjectNear = false;
        voiceController.userEnabledSpeaker = false;
      }
    } catch (e) {
      log("❌ Error while deactivating proximity lock: $e");
    }
  }

  /// call cut data listen this event
  static void handleCallCutData(dynamic data) {
    try {
      Utils.showLog("Socket Listen => callCutData: $data");

      // Inject if not already present
      if (!Get.isRegistered<CallCutController>()) {
        Get.put(CallCutController());
      }

      Get.find<CallCutController>().setCallCutData(data);
    } catch (e, st) {
      Utils.showLog("❌ Error in handleCallCutData: $e\n$st");
    }
  }

  /// Helper to check if the user is currently on any call screen.
  static bool _isOnCallScreen() {
    final route = Get.currentRoute;
    return route == AppRoutes.voiceCallScreen ||
        route == AppRoutes.videoCallScreen ||
        route == AppRoutes.incomingCallScreen ||
        route == AppRoutes.outgoingCallScreen ||
        route == AppRoutes.outgoingAudioCallScreen;
  }
}

class CallCutDataStorage {
  static String? callId;
  static String? date;
  static String? balanceUsed;
  static String? duration;
}
