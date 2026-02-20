import 'dart:async';
import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/services/native_call_bridge.dart';
import 'package:talk_in/services/permission_handler/permission_handler.dart';
import 'package:talk_in/socket/socket_emit.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/api/host_coin_api.dart';
import 'package:talk_in/ui/host_flow/host_home_screen/model/listener_coin_model.dart';
import 'package:talk_in/ui/user_flow/home_screen/api/user_coin_api.dart';
import 'package:talk_in/ui/user_flow/home_screen/model/user_coin_model.dart';
import 'package:talk_in/ui/user_flow/my_wallet_screen/model/fetch_coin_plan.dart';
import 'package:talk_in/utils/call_session_manager.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/utils.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

class VideoCallController extends GetxController {
  List<CoinPlan> coinPlan = [];

  late Map<String, dynamic> args;

  bool cameraTurn = true;
  bool isSpeakerOn = true; // Default for video
  bool userEnabledSpeaker = true;

  bool micMute = false;
  bool isCameraOff = false;

  bool remoteVideoOff = false;
  bool remoteMicMute = false;

  String? callId;
  String? callerImage;
  String? callerName;
  String? receiverName;
  String? receiverImage;
  String? designation;
  String? callerId;
  String? receiverId;
  String? callType;
  String? callMode;
  String? callerRole;
  String? receiverRole;

  int countTime = 0;

  Timer? timer;
  DateTime? startTime;
  DateTime? endTime;
  Duration? duration;
  int? minutes;
  int? seconds;
  String? finalDuration;
  String? formattedTime = "00:00";

  Widget? localView;
  Widget? remoteView;
  int? remoteViewID;
  int? localViewID;
  UserCoinModel? userCoinModel;
  ListenerCoinModel? listenerCoinModel;
  bool _isEndingCall = false;

  // Platform channel for background service
  static const platform = MethodChannel('com.app.pranayini/call_service');

  Future<void> startBackgroundService() async {
    try {
      if ((callId ?? '').trim().isEmpty) {
        log("Skipping background service start: missing callId");
        return;
      }

      // Fetch current Firebase auth token so native can use it for
      // the end-call HTTP notification if Flutter is dead.
      String? authToken;
      try {
        authToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      } catch (_) {}

      final sessionData = {
        'callId': callId ?? '',
        'callerId': callerId ?? '',
        'receiverId': receiverId ?? '',
        'callerfullName': callerName ?? '',
        'callerImage': callerImage ?? '',
        'receiverName': receiverName ?? '',
        'receiverImage': receiverImage ?? '',
        'callType': callType ?? 'video',
        'callMode': callMode ?? 'private',
        'callerRole': callerRole ?? '',
        'receiverRole': receiverRole ?? '',
        'stage': 'connected',
        'route': AppRoutes.videoCallScreen,
      };

      final result = await NativeCallBridge.startService(
        callerName: callerName ?? 'Ongoing Call',
        isVideo: true,
        sessionData: sessionData,
        authToken: authToken,
      );

      if (result == 'BLOCKED') {
        log("BLOCKED: Another call is already active in native");
        return;
      }
    } on PlatformException catch (e) {
      log("Failed to start background service: '${e.message}'.");
    }
  }

  Future<void> stopBackgroundService() async {
    try {
      await NativeCallBridge.stopService();
    } on PlatformException catch (e) {
      log("Failed to stop background service: '${e.message}'.");
    }
  }

  @override
  void onInit() async {
    args = Get.arguments as Map<String, dynamic>;
    getDataFromArgs();

    // Start foreground service only after call args are available.
    await startBackgroundService();

    await permissionManager();
    createEngine().then((_) async {
      // ZegoExpressEngine.instance.setAudioRouteToSpeaker(true); // Force Speaker for Video Call
      startListenEvent();
      await loginRoom();
      startTimer();

      // ✅ Route audio checks moved to event listeners (gated)
    });
    userCoinModel = await UserCoinApi.callApi();
    Database.onSetUserCoin(userCoinModel?.coin.toString() ?? "0");
    update([Constant.idCoinUpdate]);

    listenerCoinModel = await HostCoinApi.callApi();
    Database.onSetListenerCoin(listenerCoinModel!.coin.toString());

    super.onInit();
  }

  permissionManager() async {
    await PermissionHandler.onGetMicrophonePermission(
      onGranted: () {
        Utils.showLog("Well Done Microphone Permission ");
      },
      onDenied: () {
        Get.back();
      },
    );
    PermissionHandler.onGetCameraPermission(
      onGranted: () {
        Utils.showLog("Well Done Camera Permission ");
      },
      onDenied: () {
        Get.back();
      },
    );
  }

  @override
  void onClose() async {
    log("video call controller close");
    if (!_isEndingCall) {
      log("onClose skipped teardown: preserving active call session");
      super.onClose();
      return;
    }

    await NativeCallBridge.stopService();
    CallSessionManager.clear();

    stopListenEvent();

    stopTimer();

    await safeCleanup();

    super.onClose();
  }

  getDataFromArgs() {
    if (Get.arguments != null) {
      callId = Get.arguments["callId"] ?? "";
      callerId = Get.arguments["callerId"] ?? "";
      receiverId = Get.arguments["receiverId"] ?? "";
      receiverName = Get.arguments["receiverName"] ?? "";
      receiverImage = Get.arguments["receiverImage"] ?? "";
      callerName = Get.arguments["callerfullName"] ?? "";
      callerImage = Get.arguments["callerImage"] ?? "";
      callType = Get.arguments["callType"] ?? "";
      callMode = Get.arguments["callMode"] ?? "";
      callerRole = Get.arguments["callerRole"] ?? "";
      receiverRole = Get.arguments["receiverRole"] ?? "";
    }

    log("callId ::$callId");
    log("callerId ::$callerId");
    log("receiverId ::$receiverId");
    log("receiverName ::$receiverName");
    log("receiverImage ::$receiverImage");
    log("callerName ::$callerName");
    log("callerImage ::$callerImage");
    log("callType ::$callType");
    log("callType ::$callMode");
    log("callerRole ::$callerRole");
    log("receiverRole ::$receiverRole");
    log("callMode ::$callMode");
  }

  Future<void> startTimer() async {
    final connectedAtMs = _parseInt(args[CallSessionManager.connectedAtKey]);
    final isRestoredSession = args[CallSessionManager.restoredFlagKey] == true;

    int elapsedSeconds = 0;
    if (connectedAtMs != null) {
      startTime = DateTime.fromMillisecondsSinceEpoch(connectedAtMs);
      elapsedSeconds = DateTime.now().difference(startTime!).inSeconds.clamp(0, 99999999);
    } else {
      startTime = DateTime.now();
    }

    formattedTime = _formatDuration(elapsedSeconds);
    if (!isRestoredSession) {
      coinCutEveryOneMinute();
    }

    if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
      listenerCoinModel = await HostCoinApi.callApi();
      Database.onSetListenerCoin(listenerCoinModel!.coin.toString());
    } else {
      userCoinModel = await UserCoinApi.callApi();
      Database.onSetUserCoin(userCoinModel?.coin.toString() ?? "0");
      update([Constant.idCoinUpdate]);
    }

    update();

    timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      elapsedSeconds++;

      formattedTime = _formatDuration(elapsedSeconds);
      log('Start timer :: $formattedTime');

      /// Every 60 seconds emit the coin deduction event
      if (elapsedSeconds % 60 == 0) {
        coinCutEveryOneMinute();

        if (Database.fetchLoginUserProfileModel?.user?.isListener == true) {
          listenerCoinModel = await HostCoinApi.callApi();
          Database.onSetListenerCoin(listenerCoinModel!.coin.toString());
        } else {
          userCoinModel = await UserCoinApi.callApi();
          Database.onSetUserCoin(userCoinModel?.coin.toString() ?? "0");
        }

        log("user coin saved database  ${Database.userCoin}");
        log("listener coin saved database  ${Database.listenerCoin}");
        update();
      }

      update([Constant.idVideoCall]);
    });
  }

  int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void stopTimer() {
    endTime = DateTime.now();
    timer?.cancel();
    timer = null;

    duration = endTime?.difference(startTime!);
    minutes = duration?.inMinutes.remainder(60);
    seconds = duration?.inSeconds.remainder(60);
    finalDuration = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    log('Call Duration :: $duration');
    log('Call Duration :: $duration');
    log('Final Duration :: $finalDuration');
  }

  Future<void> destroyEngine() async {
    try {
      log("VIDEO: Destroying ZEGO engine...");

      await ZegoExpressEngine.instance.stopPreview();
      await ZegoExpressEngine.instance.stopPublishingStream();

      await ZegoExpressEngine.instance.logoutRoom(callId);

      await ZegoExpressEngine.destroyEngine();

      log("VIDEO: ZEGO ENGINE DESTROYED SUCCESSFULLY");
    } catch (e) {
      log("VIDEO: Destroy engine error: $e");
    }
  }

  bool _isZegoCleaned = false;

  /// Explicitly clear call data, stop timer, and background service
  Future<void> clearCallData() async {
    log("Ref: VideoCallController: Clearing call data...");
    _isEndingCall = true;

    stopTimer();

    await NativeCallBridge.stopService();
    await CallSessionManager.clear();

    // Use safe idempotent cleanup
    await safeCleanup();

    stopListenEvent();
  }

  Future<void> safeCleanup() async {
    if (_isZegoCleaned) return;
    _isZegoCleaned = true;

    try {
      final engine = ZegoExpressEngine.instance;

      await engine.stopPublishingStream().catchError((e) {});
      await engine.stopPreview().catchError((e) {});
      try {
        await engine.logoutRoom(callId);
      } catch (e) {
        log("VIDEO: logoutRoom cleanup error: $e");
      }

      await ZegoExpressEngine.destroyEngine();
      log("VIDEO: ZEGO ENGINE DESTROYED SAFELY");
    } catch (e) {
      log("VIDEO: SafeCleanup Error: $e");
    }
  }

  onMicMute() {
    micMute = !micMute;
    ZegoExpressEngine.instance.muteMicrophone(micMute);

    update([Constant.idMicMute, Constant.idVideoCall]);
  }

  onCameraOff() {
    Utils.showLog("***before******* $isCameraOff");

    if (isCameraOff) {
      ZegoExpressEngine.instance.enableCamera(true);
      isCameraOff = false;
    } else {
      ZegoExpressEngine.instance.enableCamera(false);
      isCameraOff = true;
    }

    Utils.showLog("****after****** $isCameraOff");

    update([Constant.idVideoTurn, Constant.idVideoCall]);
  }

  onCameraTurn() {
    cameraTurn = !cameraTurn;

    ZegoExpressEngine.instance.useFrontCamera(cameraTurn);
    update([Constant.idCameraTurn, Constant.idVideoCall]);
    // update();
  }

  Future<void> createEngine() async {
    final appId = int.tryParse(Database.settingApiModel?.data?.zegoAppId?.toString() ?? '');
    final appSign = Database.settingApiModel?.data?.zegoAppSignIn?.toString();

    await ZegoExpressEngine.createEngineWithProfile(ZegoEngineProfile(
      appId ?? 0,
      ZegoScenario.Default,
      appSign: kIsWeb ? null : appSign,
    ));
  }

  Future<void> debugForceSpeakerNow() async {
    try {
      await NativeCallBridge.forceSpeakerOn();
      log("🔥 MANUAL SPEAKER FORCE CALLED");
    } catch (e) {
      log("❌ forceSpeaker error: $e");
    }
  }

  void startListenEvent() {
    Constant.storage.write("isVideoCall", true);

    ZegoExpressEngine.onRoomUserUpdate = (roomID, updateType, List<ZegoUser> userList) {
      log('onRoomUserUpdate: roomID: $roomID, updateType: ${updateType.name}, userList: ${userList.map((e) => e.userID)}');
    };

    ZegoExpressEngine.onRemoteCameraStateUpdate = (streamID, state) {
      log("Camera is :: $state");

      if (state == ZegoRemoteDeviceState.Open) {
        remoteVideoOff = false;
      } else {
        remoteVideoOff = true;
      }
      update([Constant.idVideoCall]);
    };

    ZegoExpressEngine.onRemoteMicStateUpdate = (streamID, state) {
      log("Mic Mute is :: $state");

      if (state == ZegoRemoteDeviceState.Mute) {
        remoteMicMute = true;
      } else {
        remoteMicMute = false;
      }
      update([Constant.idVideoCall]);
    };

    ZegoExpressEngine.onRoomStreamUpdate = (roomID, updateType, List<ZegoStream> streamList, extendedData) {
      log('onRoomStreamUpdate: roomID: $roomID, updateType: $updateType, streamList: ${streamList.map((e) => e.streamID)}, extendedData: $extendedData');
      if (updateType == ZegoUpdateType.Add) {
        for (final stream in streamList) {
          startPlayStream(stream.streamID);
        }
        // ✅ Media Ready: Stream Added
        _mediaReadyForRoute = true;
        _tryForceSpeaker();
        debugForceSpeakerNow(); // <---- ADD THIS
      } else {
        for (final stream in streamList) {
          stopPlayStream(stream.streamID);
        }
      }
    };

    ZegoExpressEngine.onRoomStateUpdate = (roomID, state, errorCode, extendedData) {
      log('onRoomStateUpdate: roomID: $roomID, state: ${state.name}, errorCode: $errorCode, extendedData: $extendedData');
      if (state == ZegoRoomState.Connected) {
        // ✅ Media Ready: Connected
        _mediaReadyForRoute = true;
        _tryForceSpeaker();
      }
    };

    ZegoExpressEngine.onPublisherStateUpdate = (streamID, state, errorCode, extendedData) {
      log('onPublisherStateUpdate: streamID: $streamID, state: ${state.name}, errorCode: $errorCode, extendedData: $extendedData');
      if (state == ZegoPublisherState.Publishing) {
        // ✅ Media Ready: Publishing
        _mediaReadyForRoute = true;
        _tryForceSpeaker();
      }
    };
  }

  void stopListenEvent() {
    log("Enter in stop listen event");
    Constant.storage.write("isVideoCall", false);

    ZegoExpressEngine.onRoomUserUpdate = null;
    ZegoExpressEngine.onRoomStreamUpdate = null;
    ZegoExpressEngine.onRoomStateUpdate = (roomID, state, errorCode, extendedData) {
      if (state == ZegoRoomState.Disconnected) {
        ZegoExpressEngine.instance.muteMicrophone(false);
        ZegoExpressEngine.instance.enableCamera(true);
        ZegoExpressEngine.instance.useFrontCamera(true);

        stopTimer();
      }
    };
    ZegoExpressEngine.onPublisherStateUpdate = null;
  }

  Future<void> startPlayStream(String streamID) async {
    await ZegoExpressEngine.instance.createCanvasView((viewID) {
      remoteViewID = viewID;
      ZegoCanvas canvas = ZegoCanvas(viewID, viewMode: ZegoViewMode.AspectFill);
      ZegoExpressEngine.instance.startPlayingStream(streamID, canvas: canvas);
    }).then((canvasViewWidget) {
      remoteView = canvasViewWidget;
      update([Constant.idVideoCall]);
    });
  }

  Future<void> stopPlayStream(String streamID) async {
    ZegoExpressEngine.instance.stopPlayingStream(streamID);
    if (remoteViewID != null) {
      ZegoExpressEngine.instance.destroyCanvasView(remoteViewID!);

      /// setState
      remoteViewID = null;
      remoteView = null;
      update([Constant.idVideoCall]);
    }
  }

  Future<ZegoRoomLoginResult> loginRoom() async {
    await logoutRoom();
    final user = ZegoUser(
      Database.fetchLoginUserProfileModel?.user?.isListener == true
          ? Database.fetchLoginUserProfileModel?.user?.listenerId
          : Database.loginUserId,
      Database.loginUserName,
    );

    final roomID = callId;

    ZegoRoomConfig roomConfig = ZegoRoomConfig.defaultConfig()..isUserStatusNotify = true;

    return ZegoExpressEngine.instance.loginRoom(roomID!, user, config: roomConfig).then((ZegoRoomLoginResult loginRoomResult) {
      log('loginRoom: errorCode:${loginRoomResult.errorCode}, extendedData:${loginRoomResult.extendedData}');
      if (loginRoomResult.errorCode == 0) {
        startPreview();
        startPublish();
      } else {
        log("Login Room Failed Status Code :: ${loginRoomResult.errorCode}");
        // On restored calls, Zego room may have expired - notify user
        if (args[CallSessionManager.restoredFlagKey] == true) {
          Utils.showToast(Get.context!, "Call reconnection failed. Please try calling again.");
          Future.delayed(const Duration(seconds: 2), () {
            if (Get.currentRoute == AppRoutes.videoCallScreen) {
              onTapEndCall();
            }
          });
        }
      }
      return loginRoomResult;
    });
  }

  Future<ZegoRoomLogoutResult> logoutRoom() async {
    stopPreview();
    stopPublish();
    return ZegoExpressEngine.instance.logoutRoom(callId);
  }

  Future<void> startPreview() async {
    await ZegoExpressEngine.instance.createCanvasView((viewID) {
      localViewID = viewID;
      ZegoCanvas previewCanvas = ZegoCanvas(viewID, viewMode: ZegoViewMode.AspectFill);
      ZegoExpressEngine.instance.startPreview(canvas: previewCanvas);
    }).then((canvasViewWidget) {
      ///SetState
      localView = canvasViewWidget;
      update([Constant.idVideoCall]);
    });
  }

  Future<void> stopPreview() async {
    // ZegoExpressEngine.instance.stopPreview();
    ZegoExpressEngine.instance.stopPreview();

    if (localViewID != null) {
      await ZegoExpressEngine.instance.destroyCanvasView(localViewID!);

      ///setState
      localViewID = null;
      localView = null;
      update([Constant.idVideoCall]);
    }
  }

  Future<void> startPublish() async {
    String streamID = '${callId}_${Database.loginUserId}_call';

    return ZegoExpressEngine.instance.startPublishingStream(streamID);
  }

  Future<void> stopPublish() async {
    return ZegoExpressEngine.instance.stopPublishingStream();
  }

  bool _mediaReadyForRoute = false;

  void _tryForceSpeaker() async {
    if (!_mediaReadyForRoute) return;

    // 1. Zego Command
    await ZegoExpressEngine.instance.setAudioRouteToSpeaker(true);

    // 2. Native Override (Important for Samsung/Xiaomi)
    try {
      await NativeCallBridge.forceSpeakerOn();
      log("🔊 Native Force Speaker invoked successfully");
    } catch (e) {
      log("❌ Failed to invoke native speaker force: $e");
    }

    isSpeakerOn = true;
    userEnabledSpeaker = true;
    log("🔊 Video Call: Gated Force Speaker Applied");

    update([Constant.idVideoCall]);
  }

  void coinCutEveryOneMinute() async {
    if (callerId == Database.loginUserId) {
      SocketEmit.callCoinsDeducted(
        callerId: callerId.toString(),
        receiverId: receiverId.toString(),
        callId: callId.toString(),
        callType: callType.toString(),
        callMode: callMode.toString(),
        callerRole: callerRole.toString(),
        receiverRole: receiverRole.toString(),
      );

      update();
      return;
    }
  }

  Future<void> onTapEndCall() async {
    if (_isEndingCall) return;
    _isEndingCall = true;

    await SocketEmit.emitCallTerminated(
      callerId: callerId ?? '',
      receiverId: receiverId ?? '',
      callId: callId ?? '',
      callType: callType ?? '',
      callMode: callMode ?? '',
      callerRole: callerRole ?? '',
      receiverRole: receiverRole ?? '',
      receiverImage: receiverImage ?? '',
      receiverName: receiverName ?? '',
    );

    await clearCallData();
    if (Get.currentRoute == AppRoutes.videoCallScreen) {
      Get.back();
    }
  }
}
