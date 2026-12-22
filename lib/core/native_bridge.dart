import 'package:flutter/services.dart';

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
    this.calendarGranted = false,
    this.exactAlarmGranted = false,
    this.notificationsGranted = false,
  });

  final bool overlayGranted;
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

  // Zero-permission AudioManager media keys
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

  Future<void> mediaRewind() async {
    try {
      await _mediaControls.invokeMethod('rewind');
    } catch (_) {}
  }

  Future<void> mediaFastForward() async {
    try {
      await _mediaControls.invokeMethod('fastForward');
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
