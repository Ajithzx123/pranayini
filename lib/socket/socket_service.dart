import 'dart:developer';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:talk_in/socket/socket_emit.dart';
import 'package:talk_in/utils/api.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/utils.dart';

io.Socket? socket;

class SocketService {
  static io.Socket? getSocket() => socket;

  static Future<void> socketConnect() async {
    try {
      socket = io.io(
        Api.baseUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .setQuery({
              "globalRoom":
                  "globalRoom:${Database.fetchLoginUserProfileModel?.user?.isListener == true ? Database.fetchListenerProfileModel?.data?.id : Database.loginUserId}",
            })
            .build(),
      );

      socket!.connect();

      socket!.onConnect((_) {
        Utils.showLog("🟢 Socket Connected: ${socket!.id}");

        _emitAvailableIfAllowed();
      });

      socket!.onDisconnect((_) {
        Utils.showLog("⚫ Socket Disconnected");
      });

      socket!.onConnectError((e) {
        Utils.showLog("❌ Socket Error: $e");
      });
    } catch (e) {
      Utils.showLog("❌ Socket Exception: $e");
    }
  }

  static void socketDisconnect() {
    socket?.disconnect();
    socket = null;
  }

  /// 🔑 central check
  static void _emitAvailableIfAllowed() {
    final isListener =
        Database.fetchLoginUserProfileModel?.user?.isListener == true;

    if (!isListener) return;

    final profile = Database.fetchListenerProfileModel?.data;

    final permissionOn =
        profile?.isAvailableForPrivateAudioCall == true ||
        profile?.isAvailableForPrivateVideoCall == true ||
        profile?.isAvailableForRandomAudioCall == true ||
        profile?.isAvailableForRandomVideoCall == true;

    if (permissionOn) {
      SocketEmit.emitListenerAvailable(profile!.id.toString());
    } else {
      SocketEmit.emitListenerOffline(profile!.id.toString());
    }
  }
}
