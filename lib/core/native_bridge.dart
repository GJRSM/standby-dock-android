import 'dart:async';

import 'package:flutter/services.dart';

class MediaPlaybackInfo {
  const MediaPlaybackInfo({
    this.hasSession = false,
    this.isPlaying = false,
    this.title = '',
    this.artist = '',
    this.album = '',
    this.packageName = '',
    this.appLabel = '',
    this.durationMs = 0,
    this.positionMs = 0,
    this.playbackSpeed = 1.0,
    this.syncedAtEpochMs = 0,
    this.artKey = '',
    this.artworkBytes,
  });

  final bool hasSession;
  final bool isPlaying;
  final String title;
  final String artist;
  final String album;
  final String packageName;
  final String appLabel;
  final int durationMs;
  final int positionMs;
  final double playbackSpeed;
  final int syncedAtEpochMs;
  final String artKey;
  final Uint8List? artworkBytes;

  int currentEstimatedPositionMs() {
    if (!isPlaying || syncedAtEpochMs <= 0) return positionMs;
    final elapsed = DateTime.now().millisecondsSinceEpoch - syncedAtEpochMs;
    final est = positionMs + (elapsed * playbackSpeed).round();
    if (durationMs > 0) return est.clamp(0, durationMs);
    return est.clamp(0, 1 << 30);
  }

  MediaPlaybackInfo copyWith({
    bool? hasSession,
    bool? isPlaying,
    String? title,
    String? artist,
    String? album,
    String? packageName,
    String? appLabel,
    int? durationMs,
    int? positionMs,
    double? playbackSpeed,
    int? syncedAtEpochMs,
    String? artKey,
    Uint8List? artworkBytes,
  }) {
    return MediaPlaybackInfo(
      hasSession: hasSession ?? this.hasSession,
      isPlaying: isPlaying ?? this.isPlaying,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      packageName: packageName ?? this.packageName,
      appLabel: appLabel ?? this.appLabel,
      durationMs: durationMs ?? this.durationMs,
      positionMs: positionMs ?? this.positionMs,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      syncedAtEpochMs: syncedAtEpochMs ?? this.syncedAtEpochMs,
      artKey: artKey ?? this.artKey,
      artworkBytes: artworkBytes ?? this.artworkBytes,
    );
  }

  factory MediaPlaybackInfo.fromMap(
    Map<dynamic, dynamic>? map, {
    MediaPlaybackInfo? previous,
  }) {
    if (map == null) return const MediaPlaybackInfo();
    final artIncluded = (map['artIncluded'] as bool?) ?? true;
    final artKey = (map['artKey'] as String?) ?? '';
    final rawArt = map['artworkBytes'];
    Uint8List? bytes;
    if (rawArt is Uint8List && rawArt.isNotEmpty) {
      bytes = rawArt;
    } else if (!artIncluded && previous != null && previous.artKey == artKey) {
      bytes = previous.artworkBytes;
    }
    return MediaPlaybackInfo(
      hasSession: (map['hasSession'] as bool?) ?? false,
      isPlaying: (map['isPlaying'] as bool?) ?? false,
      title: (map['title'] as String?) ?? '',
      artist: (map['artist'] as String?) ?? '',
      album: (map['album'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
      appLabel: (map['appLabel'] as String?) ?? '',
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      positionMs: (map['positionMs'] as num?)?.toInt() ?? 0,
      playbackSpeed: (map['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
      syncedAtEpochMs: (map['syncedAtEpochMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      artKey: artKey,
      artworkBytes: bytes,
    );
  }
}

class BatterySnapshot {
  const BatterySnapshot({
    this.level = 100,
    this.isCharging = false,
  });

  final int level;
  final bool isCharging;
}

class PermissionSnapshot {
  const PermissionSnapshot({
    this.overlayGranted = false,
    this.notificationListenerGranted = false,
    this.calendarGranted = false,
    this.exactAlarmGranted = false,
    this.notificationsGranted = false,
  });

  final bool overlayGranted;
  final bool notificationListenerGranted;
  final bool calendarGranted;
  final bool exactAlarmGranted;
  final bool notificationsGranted;
}

class NativeBridge {
  NativeBridge._();

  static final NativeBridge instance = NativeBridge._();

  static const MethodChannel _bridge =
      MethodChannel('com.standby.dock/native_bridge');
  static const MethodChannel _mediaControls =
      MethodChannel('com.standby.dock/media_controls');
  static const EventChannel _mediaEvents =
      EventChannel('com.standby.dock/media_events');

  Stream<Map<dynamic, dynamic>> mediaEventStream() {
    try {
      return _mediaEvents
          .receiveBroadcastStream()
          .where((e) => e is Map)
          .cast<Map<dynamic, dynamic>>()
          .handleError((_) {});
    } catch (_) {
      return const Stream.empty();
    }
  }

  Future<String?> loadString(String key) async {
    try {
      return await _bridge.invokeMethod<String>('loadString', {'key': key});
    } catch (_) {
      return null;
    }
  }

  Future<void> saveString(String key, String value) async {
    try {
      await _bridge.invokeMethod('saveString', {'key': key, 'value': value});
    } catch (_) {}
  }

  Future<BatterySnapshot> getBattery() async {
    try {
      final map = await _bridge.invokeMapMethod<String, dynamic>('getBattery');
      if (map == null) return const BatterySnapshot();
      return BatterySnapshot(
        level: (map['level'] as num?)?.toInt() ?? 100,
        isCharging: (map['isCharging'] as bool?) ?? false,
      );
    } catch (_) {
      return const BatterySnapshot();
    }
  }

  Future<PermissionSnapshot> getPermissions() async {
    try {
      final map =
          await _bridge.invokeMapMethod<String, dynamic>('getPermissions');
      if (map == null) return const PermissionSnapshot();
      return PermissionSnapshot(
        overlayGranted: (map['overlayGranted'] as bool?) ?? false,
        notificationListenerGranted:
            (map['notificationListenerGranted'] as bool?) ?? false,
        calendarGranted: (map['calendarGranted'] as bool?) ?? false,
        exactAlarmGranted: (map['exactAlarmGranted'] as bool?) ?? false,
        notificationsGranted: (map['notificationsGranted'] as bool?) ?? false,
      );
    } catch (_) {
      return const PermissionSnapshot();
    }
  }

  Future<void> requestPermission(String type) async {
    try {
      await _bridge.invokeMethod('requestPermission', {'type': type});
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> fetchCalendarEvents() async {
    try {
      final list = await _bridge.invokeListMethod<dynamic>('getCalendarEvents');
      if (list == null) return const [];
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> setImmersiveDock(bool enabled) async {
    try {
      await _bridge.invokeMethod('setImmersiveDock', {'enabled': enabled});
    } catch (_) {}
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _bridge.invokeMethod('setKeepScreenOn', {'enabled': enabled});
    } catch (_) {}
  }

  Future<void> setChargeAutoLaunch(bool enabled) async {
    try {
      await _bridge.invokeMethod('setChargeAutoLaunch', {'enabled': enabled});
    } catch (_) {}
  }

  Future<void> scheduleAlarm({
    required int id,
    required int hour,
    required int minute,
    required String label,
  }) async {
    try {
      await _bridge.invokeMethod('scheduleAlarm', {
        'id': id,
        'hour': hour,
        'minute': minute,
        'label': label,
      });
    } catch (_) {}
  }

  Future<void> cancelAlarm(int id) async {
    try {
      await _bridge.invokeMethod('cancelAlarm', {'id': id});
    } catch (_) {}
  }

  Future<void> snoozeAlarm({required int id, required String label}) async {
    try {
      await _bridge.invokeMethod('snoozeAlarm', {'id': id, 'label': label});
    } catch (_) {}
  }

  Future<void> scheduleReminder({
    required int id,
    required int triggerAtMillis,
    required String title,
    required String subtitle,
  }) async {
    try {
      await _bridge.invokeMethod('scheduleReminder', {
        'id': id,
        'triggerAtMillis': triggerAtMillis,
        'title': title,
        'subtitle': subtitle,
      });
    } catch (_) {}
  }

  Future<void> cancelReminder(int id) async {
    try {
      await _bridge.invokeMethod('cancelReminder', {'id': id});
    } catch (_) {}
  }

  Future<void> stopAlarmAudio() async {
    try {
      await _bridge.invokeMethod('stopAlarmAudio');
    } catch (_) {}
  }

  Future<void> playPomodoroChime() async {
    try {
      await _bridge.invokeMethod('playPomodoroChime');
    } catch (_) {}
  }

  Future<void> setVibrationConfig({
    required bool alarmVibrate,
    required bool hapticsEnabled,
    required String pattern,
    required int intensity,
  }) async {
    try {
      await _bridge.invokeMethod('setVibrationConfig', {
        'alarmVibrate': alarmVibrate,
        'hapticsEnabled': hapticsEnabled,
        'pattern': pattern,
        'intensity': intensity,
      });
    } catch (_) {}
  }

  Future<void> testVibration({
    required String pattern,
    required int intensity,
  }) async {
    try {
      await _bridge.invokeMethod('testVibration', {
        'pattern': pattern,
        'intensity': intensity,
      });
    } catch (_) {}
  }

  Future<void> stopVibration() async {
    try {
      await _bridge.invokeMethod('stopVibration');
    } catch (_) {}
  }

  Future<void> hapticPulse({int durationMs = 16, int intensity = 140}) async {
    try {
      await _bridge.invokeMethod('hapticPulse', {
        'durationMs': durationMs,
        'intensity': intensity,
      });
    } catch (_) {}
  }

  Future<void> shredHaptic() async {
    try {
      await _bridge.invokeMethod('shredHaptic');
    } catch (_) {}
  }

  Future<void> openUrl(String url) async {
    try {
      await _bridge.invokeMethod('openUrl', {'url': url});
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> consumePendingAlarmRing() async {
    try {
      final map = await _bridge
          .invokeMapMethod<String, dynamic>('consumePendingAlarmRing');
      return map;
    } catch (_) {
      return null;
    }
  }

  // Real MediaSession transport controls with AudioManager fallback
  Future<void> mediaPlayPause() async {
    try {
      await _mediaControls.invokeMethod('playPause');
    } catch (_) {}
  }

  Future<void> mediaNext() async {
    try {
      await _mediaControls.invokeMethod('next');
    } catch (_) {}
  }

  Future<void> mediaPrevious() async {
    try {
      await _mediaControls.invokeMethod('previous');
    } catch (_) {}
  }

  Future<void> mediaSeekTo(int positionMs) async {
    try {
      await _mediaControls.invokeMethod('seekTo', {'positionMs': positionMs});
    } catch (_) {}
  }

  Future<void> mediaSkipByMs(int deltaMs) async {
    try {
      await _mediaControls.invokeMethod('skipByMs', {'deltaMs': deltaMs});
    } catch (_) {}
  }

  Future<void> mediaRefresh() async {
    try {
      await _mediaControls.invokeMethod('refresh');
    } catch (_) {}
  }

  Future<bool> isMusicActive() async {
    try {
      return await _mediaControls.invokeMethod<bool>('isMusicActive') ?? false;
    } catch (_) {
      return false;
    }
  }
}
