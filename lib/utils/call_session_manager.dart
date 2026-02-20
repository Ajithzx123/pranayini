import 'package:get/get.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/utils.dart';

class CallSessionSnapshot {
  final String route;
  final String stage;
  final Map<String, dynamic> arguments;
  final int updatedAtMs;

  const CallSessionSnapshot({
    required this.route,
    required this.stage,
    required this.arguments,
    required this.updatedAtMs,
  });
}

class CallSessionManager {
  static const String _storageKey = 'active_call_session_v1';
  static const String restoredFlagKey = '_restoredCallSession';
  static const String connectedAtKey = 'callConnectedAtMs';

  static const String _stageIncoming = 'incoming';
  static const String _stageOutgoing = 'outgoing';
  static const String _stageConnected = 'connected';

  static const int _ttlIncomingOrOutgoingMs = 2 * 60 * 1000; // 2 minutes
  static const int _ttlConnectedMs = 2 * 60 * 60 * 1000; // 2 hours

  static Future<void> saveIncoming(Map<String, dynamic> arguments) async {
    await _save(
      route: AppRoutes.incomingCallScreen,
      stage: _stageIncoming,
      arguments: arguments,
    );
  }

  static Future<void> saveOutgoing(Map<String, dynamic> arguments) async {
    final callType = (arguments['callType'] ?? '').toString();
    final route = callType == 'audio'
        ? AppRoutes.outgoingAudioCallScreen
        : AppRoutes.outgoingCallScreen;

    await _save(
      route: route,
      stage: _stageOutgoing,
      arguments: arguments,
    );
  }

  static Future<void> saveConnected({
    required String route,
    required Map<String, dynamic> arguments,
  }) async {
    await _save(
      route: route,
      stage: _stageConnected,
      arguments: arguments,
    );
  }

  static Future<void> clear() async {
    await Database.localStorage.remove(_storageKey);
  }

  static CallSessionSnapshot? readValidSession() {
    final raw = Database.localStorage.read(_storageKey);
    if (raw is! Map) return null;

    final map = Map<String, dynamic>.from(raw);
    final route = map['route']?.toString();
    final stage = map['stage']?.toString() ?? _stageConnected;
    final updatedAtMs = map['updatedAtMs'] is int
        ? map['updatedAtMs'] as int
        : int.tryParse(map['updatedAtMs']?.toString() ?? '');
    final argsRaw = map['arguments'];

    if (route == null ||
        !_isCallRoute(route) ||
        updatedAtMs == null ||
        argsRaw is! Map) {
      clear();
      return null;
    }

    final ttlMs =
        stage == _stageConnected ? _ttlConnectedMs : _ttlIncomingOrOutgoingMs;
    final ageMs = DateTime.now().millisecondsSinceEpoch - updatedAtMs;
    if (ageMs > ttlMs) {
      clear();
      return null;
    }

    final arguments = Map<String, dynamic>.from(argsRaw);
    if (stage == _stageConnected &&
        _parseInt(arguments[connectedAtKey]) == null) {
      arguments[connectedAtKey] = updatedAtMs;
    }

    return CallSessionSnapshot(
      route: route,
      stage: stage,
      arguments: arguments,
      updatedAtMs: updatedAtMs,
    );
  }

  static Future<void> restoreIfAvailable() async {
    final snapshot = readValidSession();
    if (snapshot == null) return;

    if (_isCallRoute(Get.currentRoute) || Get.currentRoute == snapshot.route) {
      return;
    }

    Utils.showLog(
      'Restoring active call session: route=${snapshot.route}, stage=${snapshot.stage}',
    );

    await Future<void>.delayed(const Duration(milliseconds: 150));

    if (_isCallRoute(Get.currentRoute) || Get.currentRoute == snapshot.route) {
      return;
    }

    final restoreArguments = Map<String, dynamic>.from(snapshot.arguments)
      ..[restoredFlagKey] = true;

    Get.toNamed(snapshot.route, arguments: restoreArguments);
  }

  static bool isCallRoute(String? route) => _isCallRoute(route);

  static bool hasConnectedSessionForCallId(String? callId) {
    if (callId == null || callId.isEmpty) return false;
    final snapshot = readValidSession();
    if (snapshot == null || snapshot.stage != _stageConnected) return false;
    return snapshot.arguments['callId']?.toString() == callId;
  }

  static bool _isCallRoute(String? route) {
    if (route == null || route.isEmpty) return false;

    return route == AppRoutes.incomingCallScreen ||
        route == AppRoutes.outgoingCallScreen ||
        route == AppRoutes.outgoingAudioCallScreen ||
        route == AppRoutes.voiceCallScreen ||
        route == AppRoutes.videoCallScreen;
  }

  static Future<void> _save({
    required String route,
    required String stage,
    required Map<String, dynamic> arguments,
  }) async {
    if (!_isCallRoute(route)) return;

    final serializedArgs = <String, dynamic>{};
    arguments.forEach((key, value) {
      final normalizedKey = key.toString();
      if (normalizedKey.startsWith('_')) return;
      serializedArgs[normalizedKey] = value;
    });

    if (stage == _stageConnected) {
      final callId = serializedArgs['callId']?.toString();
      final existingConnectedAt = _parseInt(serializedArgs[connectedAtKey]);

      if (existingConnectedAt == null) {
        int? restoredConnectedAt;
        final raw = Database.localStorage.read(_storageKey);
        if (raw is Map) {
          final existing = Map<String, dynamic>.from(raw);
          final existingStage = existing['stage']?.toString();
          final existingArgsRaw = existing['arguments'];
          if (existingStage == _stageConnected && existingArgsRaw is Map) {
            final existingArgs = Map<String, dynamic>.from(existingArgsRaw);
            final existingCallId = existingArgs['callId']?.toString();
            if (callId != null &&
                existingCallId != null &&
                callId == existingCallId) {
              restoredConnectedAt = _parseInt(existingArgs[connectedAtKey]);
            }
          }
        }

        serializedArgs[connectedAtKey] =
            restoredConnectedAt ?? DateTime.now().millisecondsSinceEpoch;
      }
    }

    await Database.localStorage.write(_storageKey, {
      'route': route,
      'stage': stage,
      'arguments': serializedArgs,
      'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
