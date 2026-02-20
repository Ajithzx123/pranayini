import 'package:talk_in/ui/user_flow/home_screen/model/top_listeners_model.dart';

class ListenerStatusSync {
  static bool applyStatusUpdate(
      List<TopListeners> listeners, dynamic eventData) {
    if (listeners.isEmpty) return false;

    final payload = _normalizePayload(eventData);
    final listenerId = _extractListenerId(payload);
    if (listenerId == null || listenerId.isEmpty) return false;

    var updated = false;
    for (final listener in listeners) {
      if (listener.id != listenerId) continue;
      _applyStatus(listener, payload);
      updated = true;
    }

    return updated;
  }

  static Map<String, dynamic> _normalizePayload(dynamic rawData) {
    final root = _toMap(rawData);
    if (root.isEmpty) return const {};

    final merged = <String, dynamic>{...root};
    merged.addAll(_toMap(root['data']));
    merged.addAll(_toMap(root['listener']));
    merged.addAll(_toMap(root['status']));

    return merged;
  }

  static String? _extractListenerId(Map<String, dynamic> payload) {
    final candidates = [
      payload['listenerId'],
      payload['listenerID'],
      payload['listener_id'],
      payload['_id'],
      payload['id'],
    ];

    for (final candidate in candidates) {
      final parsed = _asString(candidate);
      if (parsed != null && parsed.isNotEmpty) {
        return parsed;
      }
    }

    return null;
  }

  static void _applyStatus(
      TopListeners listener, Map<String, dynamic> payload) {
    final statusLabel = _extractStatusLabel(payload);
    final explicitOnline =
        _asBool(payload['isOnline']) ?? _asBool(payload['online']);

    if (statusLabel != null) {
      listener.statusLabel = statusLabel;
      listener.isOnline = explicitOnline ?? (statusLabel != 'Offline');
    } else if (explicitOnline != null) {
      listener.isOnline = explicitOnline;
      listener.statusLabel = explicitOnline ? 'Available' : 'Offline';
    }

    final privateAudio = _asBool(payload['isAvailableForPrivateAudioCall']);
    final privateVideo = _asBool(payload['isAvailableForPrivateVideoCall']);
    final randomAudio = _asBool(payload['isAvailableForRandomAudioCall']);
    final randomVideo = _asBool(payload['isAvailableForRandomVideoCall']);
    final chat = _asBool(payload['isAvailableForChat']);

    if (privateAudio != null) {
      listener.isAvailableForPrivateAudioCall = privateAudio;
    }
    if (privateVideo != null) {
      listener.isAvailableForPrivateVideoCall = privateVideo;
    }
    if (randomAudio != null) {
      listener.isAvailableForRandomAudioCall = randomAudio;
    }
    if (randomVideo != null) {
      listener.isAvailableForRandomVideoCall = randomVideo;
    }
    if (chat != null) {
      listener.isAvailableForChat = chat;
    }

    if (statusLabel == 'On Call' || statusLabel == 'Offline') {
      listener.isAvailableForPrivateAudioCall = false;
      listener.isAvailableForPrivateVideoCall = false;
      listener.isAvailableForRandomAudioCall = false;
      listener.isAvailableForRandomVideoCall = false;
    }
  }

  static String? _extractStatusLabel(Map<String, dynamic> payload) {
    final explicit = _asString(payload['statusLabel']) ??
        _asString(payload['listenerStatusLabel']);
    if (explicit != null) return _normalizeStatusLabel(explicit);

    final raw = _asString(payload['status']) ??
        _asString(payload['listenerStatus']) ??
        _asString(payload['state']) ??
        _asString(payload['event']) ??
        _asString(payload['type']) ??
        _asString(payload['action']);
    if (raw != null) return _normalizeStatusLabel(raw);

    return null;
  }

  static String? _normalizeStatusLabel(String rawStatus) {
    final normalized = rawStatus.trim().toLowerCase();

    switch (normalized) {
      case 'available':
      case 'online':
      case 'active':
      case 'listeneravailable':
        return 'Available';
      case 'on call':
      case 'on_call':
      case 'oncall':
      case 'in call':
      case 'busy':
      case 'listeneroncall':
        return 'On Call';
      case 'offline':
      case 'off':
      case 'inactive':
      case 'listeneroffline':
        return 'Offline';
      default:
        return null;
    }
  }

  static Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }
    if (value is Map) {
      return value.map((key, data) => MapEntry(key.toString(), data));
    }
    return const {};
  }

  static String? _asString(dynamic value) {
    if (value == null) return null;
    final parsed = value.toString().trim();
    return parsed.isEmpty ? null : parsed;
  }

  static bool? _asBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
        return true;
      }
      if (normalized == 'false' || normalized == '0' || normalized == 'no') {
        return false;
      }
    }
    return null;
  }
}
