/// updated code
library;

import 'dart:math';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/custom/dialog/app_restart_dialog.dart';
import 'package:talk_in/main.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/services/permission_handler/permission_handler.dart';
import 'package:talk_in/socket/socket_emit.dart';
import 'package:talk_in/utils/app_color.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/utils.dart';

class NotificationServices {
  static FirebaseMessaging messaging = FirebaseMessaging.instance;

  static Future<void> init() async {
    await AwesomeNotifications().initialize(
        null,
        [
          NotificationChannel(
            channelKey: 'call_channel',
            channelName: 'Call Channel',
            channelDescription: 'Channel for incoming call notifications',
            defaultColor: Colors.green,
            importance: NotificationImportance.Max,
            locked: true,
            channelShowBadge: true,
            playSound: true,
            enableVibration: true,
          ),
          NotificationChannel(
            channelKey: 'chat_channel',
            channelName: 'Chat Channel',
            channelDescription: 'Channel for chat notifications',
            defaultColor: Colors.blue,
            importance: NotificationImportance.High,
            channelShowBadge: true,
            playSound: true,
            enableVibration: true,
          ),
        ],
        debug: true);

    // Removal: Permissions are now handled centrally in valid PermissionHandler.requestAllPermissions()
    // bool isAllowed = await AwesomeNotifications().isNotificationAllowed();
    // if (!isAllowed) {
    //   await AwesomeNotifications().requestPermissionToSendNotifications();
    // }
    // await AwesomeNotifications().requestPermissionToSendNotifications();

    AwesomeNotifications().setListeners(
      onActionReceivedMethod: onAwesomeNotificationActionReceived,
    );

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );
  }

  static Future<void> onAwesomeNotificationActionReceived(
    ReceivedAction receivedAction,
  ) async {
    Utils.showLog(
      "Awesome notification action received: ${receivedAction.buttonKeyPressed}",
    );

    if (receivedAction.payload != null && receivedAction.payload!.isNotEmpty) {
      final data = receivedAction.payload!;

      if (receivedAction.buttonKeyPressed == 'ACCEPT') {
        await AwesomeNotifications().dismiss(receivedAction.id!);
        await AwesomeNotifications().cancelNotificationsByChannelKey('call_channel');
        await AwesomeNotifications().cancelAll();

        PermissionHandler.onGetCameraPermission(
          onGranted: () {
            PermissionHandler.onGetMicrophonePermission(
              onGranted: () async {
                SocketEmit.emitCallResponseProcessed(
                  callerId: data['callerId']!,
                  receiverId: data['receiverId']!,
                  callId: data['callId']!,
                  isAccept: true,
                  callType: data['callType'] ?? 'audio',
                  callMode: data['callMode'] ?? 'private',
                  callerRole: data['callerRole'] ?? '',
                  receiverRole: data['receiverRole'] ?? '',
                  receiverName: data['receiverName'] ?? '',
                  receiverImage: data['receiverImage'] ?? '',
                  callerName: data['callerfullName'] ?? '',
                  callerImage: data['callerImage'] ?? '',
                );
              },
            );
          },
        );
      } else if (receivedAction.buttonKeyPressed == 'DECLINE') {
        await AwesomeNotifications().dismiss(receivedAction.id!);
        SocketEmit.emitCallResponseProcessed(
          callerId: data['callerId']!,
          receiverId: data['receiverId']!,
          callId: data['callId']!,
          isAccept: false,
          callType: data['callType'] ?? 'audio',
          callMode: data['callMode'] ?? 'private',
          callerRole: data['callerRole'] ?? '',
          receiverRole: data['receiverRole'] ?? '',
          receiverName: data['receiverName'] ?? '',
          receiverImage: data['receiverImage'] ?? '',
          callerName: data['callerfullName'] ?? '',
          callerImage: data['callerImage'] ?? '',
        );
      } else {
        Utils.showLog("handle notification navigation");
        onHandleNotificationNavigation(data);
      }
    }
  }

  static void onHandleNotificationNavigation(Map<String, dynamic> data) {
    if (data["type"] == "CHAT") {
      Utils.showLog("Enter in notification tap chat********************");

      if (Database.fetchLoginUserProfileModel?.user?.isListener == false) {
        Utils.showLog("User chat screen *******************************");

        // Navigate to personal chat screen (user)
        Get.toNamed(
          AppRoutes.personalChatScreen,
          arguments: [
            data['senderId'],
            data['senderName'],
            data['isOnline'],
            data['senderProfilePic'],
            data['ratePrivateAudioCall'],
            data['ratePrivateVideoCall'],
            data['isFake'] ?? false,
            data['video'],
            data['isAvailableForPrivateVideoCall'],
            data['isAvailableForPrivateAudioCall'],
          ],
        );
      } else {
        Utils.showLog("Listener chat screen *******************************");

        // Navigate to personal chat screen (host)
        Get.toNamed(
          AppRoutes.hostPersonalChatScreen,
          arguments: [
            data['senderId'],
            data['senderName'],
            data['isOnline'],
            data['senderProfilePic'],
          ],
        );
      }
    } else if (data["type"] == "missed_call") {
      Get.toNamed(
        AppRoutes.profileDetailScreenView,
        arguments: data['callerId'],
      );
    } else {
      Utils.showLog("Enter in else****************************");
    }
  }

  static Future<void> showAwesomeNotification(RemoteMessage message) async {
    Utils.showLog("show awesome notification AAA");

    String type = message.data['type'] ?? '';
    String channelKey = 'chat_channel';
    NotificationCategory category = NotificationCategory.Message;
    List<NotificationActionButton> actions = [];
    if (currentAppLifecycleState != AppLifecycleState.resumed) {
      Utils.showLog("incoming call resumed notification ........");
      if (type == 'callIncoming') {
        Utils.showLog("callIncoming notification ........");
        channelKey = 'call_channel';
        category = NotificationCategory.Call;
        actions = [
          NotificationActionButton(
            key: 'ACCEPT',
            label: 'Accept',
            color: Colors.green,
          ),
          NotificationActionButton(
            key: 'DECLINE',
            label: 'Decline',
            color: Colors.red,
          ),
        ];
      }
    } else {
      Utils.showLog("incoming call not resumed notification ........");
    }

    int getUniqueNotificationId() {
      var randomNumber = Random();
      var resultOne = randomNumber.nextInt(2000);
      var resultTwo = randomNumber.nextInt(100);
      if (resultTwo >= resultOne) resultTwo += 1;
      return resultTwo;
    }

    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: getUniqueNotificationId(),
        channelKey: channelKey,
        // title: message.notification?.title ?? 'Notification',
        // body: message.notification?.body ?? 'You have a new message',
        title: message.data['title'] ?? 'Notification',
        body: message.data['body'] ?? 'You have a new message',
        category: category,
        icon: 'resource://mipmap/ic_notification',
        payload: message.data.map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        ),
        notificationLayout: NotificationLayout.Default,
        displayOnForeground: true,
        displayOnBackground: true,
        wakeUpScreen: (channelKey == 'call_channel'),
        fullScreenIntent: (channelKey == 'call_channel'),
        criticalAlert: (channelKey == 'call_channel'),
        autoDismissible: (channelKey != 'call_channel'),
        timeoutAfter: (channelKey == 'call_channel')
            ? const Duration(seconds: 60) // Extended for calls
            : null,
      ),
      actionButtons: actions,
    );
  }

  static Future<void> firebaseInit() async {
    Utils.showLog("notification firebase init");

    // Handle foreground messages

    FirebaseMessaging.onMessage.listen((message) {
      Utils.showLog(
        "Notification service firebase init => $currentAppLifecycleState",
      );
      Utils.showLog("Notification AAA => ${message.data}");
      // Utils.showLog("Notification data AAA => $jsonEncode($message)");
      Utils.showLog("Notification => ${message.data["type"]}");

      // Log both data and notification content for debugging
      Utils.showLog("Data Title => ${message.data['title']}");
      Utils.showLog("Data Body => ${message.data['body']}");
      Utils.showLog(
        "Notification Title => ${message.notification?.title.toString()}",
      );
      Utils.showLog(
        "Notification Body => ${message.notification?.body.toString()}",
      );

      // if (message.data["type"] == null) return;

      // Always show custom notification regardless of app state
      if (currentAppLifecycleState == AppLifecycleState.resumed) {
        Utils.showLog("app is in the foreground.");
        if ((Get.currentRoute == AppRoutes.personalChatScreen || Get.currentRoute == AppRoutes.hostPersonalChatScreen) &&
            message.data["type"] == "CHAT") {
          Utils.showLog(
            "User is already on a chat screen. Suppressing notification.",
          );
        } else if (message.data['type'] == 'listener_verified') {
          Get.dialog(
            barrierDismissible: false,
            barrierColor: AppColors.black.withValues(alpha: 0.8),
            Dialog(
              backgroundColor: AppColors.transparent,
              shadowColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              child: const AppRestartDialog(),
            ),
          );
        } else {
          showAwesomeNotification(message);
        }
      } else if ((currentAppLifecycleState == AppLifecycleState.paused)) {
        Utils.showLog("app is in background/paused.");
        showAwesomeNotification(message);
      }
    });

    // Handle background/terminated app notifications
    FirebaseMessaging.onBackgroundMessage(backgroundNotification);
    // FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Handle notification tap when app was in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      Utils.showLog("App opened from notification: ${message.data}");
      onHandleNotificationNavigation(message.data);
    });
  }
}

@pragma('vm:entry-point')
Future<void> backgroundNotification(RemoteMessage message) async {
  Utils.showLog("background notification AAA");
  // await Firebase.initializeApp();
  await NotificationServices.showAwesomeNotification(message);
}
