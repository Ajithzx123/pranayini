import 'package:flutter/widgets.dart';
import 'package:talk_in/socket/socket_emit.dart';
import 'package:talk_in/utils/database.dart';

class AppLifecycleHandler extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final listenerId = Database.fetchListenerProfileModel?.data?.id;
    if (listenerId == null) return;

    if (state == AppLifecycleState.resumed) {
      // ✅ App opened / resumed
      SocketEmit.emitListenerAvailable(listenerId.toString());
    }

    // ❌ DO NOTHING on paused / detached
    // NO emitListenerOffline here
  }
}
