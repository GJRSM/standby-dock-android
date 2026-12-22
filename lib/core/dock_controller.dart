import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../models/calendar_entry.dart';
import '../models/pomodoro_state.dart';
import '../models/schedule_event.dart';
import 'native_bridge.dart';
import 'theme_presets.dart';

enum ClockFace {
  floatDuoTone,
  editorialSerif,
  splitFlap,
  radialBattery,
  analogClassic,
  mechanicalTourbillon,
}

extension ClockFaceInfo on ClockFace {
  String get name {
    switch (this) {
      case ClockFace.floatDuoTone:
        return 'Float Duo-Tone';
      case ClockFace.editorialSerif:
        return 'Editorial Serif';
      case ClockFace.splitFlap:
        return 'Split-Flap Flip';
      case ClockFace.radialBattery:
        return 'Radial Battery';
      case ClockFace.analogClassic:
        return 'Analog Watch';
      case ClockFace.mechanicalTourbillon:
        return 'Tourbillon Mech';
    }
  }
}

enum AlarmVibrationPattern {
  gentle,
  pulse,
  heartbeat,
  strong,
}

extension AlarmVibrationPatternInfo on AlarmVibrationPattern {
  String get key => name;

  String get label {
    switch (this) {
      case AlarmVibrationPattern.gentle:
        return 'Gentle';
      case AlarmVibrationPattern.pulse:
        return 'Pulse';
      case AlarmVibrationPattern.heartbeat:
        return 'Heartbeat';
      case AlarmVibrationPattern.strong:
        return 'Strong';
    }
  }

  static AlarmVibrationPattern fromKey(String? raw) {
    for (final v in AlarmVibrationPattern.values) {
      if (v.name == raw) return v;
    }
    return AlarmVibrationPattern.pulse;
  }
}

enum TimelineStyle {
  appleBar,
  waveform,
  mirrorWave,
  dotLine,
}

extension TimelineStyleInfo on TimelineStyle {
  String get key => name;

  String get label {
    switch (this) {
      case TimelineStyle.appleBar:
        return 'Apple Bar';
      case TimelineStyle.waveform:
        return 'Waveform';
      case TimelineStyle.mirrorWave:
        return 'Mirror Wave';
      case TimelineStyle.dotLine:
        return 'Dot Line';
    }
  }

  static TimelineStyle fromKey(String? raw) {
    for (final s in TimelineStyle.values) {
      if (s.name == raw) return s;
    }
    return TimelineStyle.appleBar;
  }
}

enum WidgetSlide {
  pomodoro,
  agenda,
  calendar,
  media,
  alarms,
}

extension WidgetSlideInfo on WidgetSlide {
  String get label {
    switch (this) {
      case WidgetSlide.pomodoro:
        return 'POMODORO';
      case WidgetSlide.agenda:
        return 'AGENDA';
      case WidgetSlide.calendar:
        return 'CALENDAR';
      case WidgetSlide.media:
        return 'NOW PLAYING';
      case WidgetSlide.alarms:
        return 'ALARMS';
    }
  }

  String get shortLabel {
    switch (this) {
      case WidgetSlide.pomodoro:
        return 'Focus';
      case WidgetSlide.agenda:
        return 'Tasks';
      case WidgetSlide.calendar:
        return 'Cal';
      case WidgetSlide.media:
        return 'Media';
      case WidgetSlide.alarms:
        return 'Alarm';
    }
  }
}

class DockController extends ChangeNotifier {
  DockController({NativeBridge? bridge}) : _bridge = bridge ?? NativeBridge.instance;

  final NativeBridge _bridge;

  static const String _storageKey = 'standby_dock_state_v3';
  static const String _historyStorageKey = 'standby_dock_pomodoro_history_v1';

  int _themeIndex = 0; // Claude Warm default
  int _clockFaceIndex = 0;
  int _activeSlideIndex = 0;
  bool _use24Hour = false;
  bool _pixelShiftEnabled = true;
  bool _chargeAutoLaunch = true;
  int _slideshowIntervalSeconds = 0;
  bool _alarmVibrateEnabled = true;
  bool _hapticsEnabled = true;
  AlarmVibrationPattern _alarmVibrationPattern = AlarmVibrationPattern.pulse;
  int _vibrationIntensity = 200;
  TimelineStyle _timelineStyle = TimelineStyle.appleBar;

  DateTime _now = DateTime.now();
  BatterySnapshot _battery = const BatterySnapshot(level: 100, isCharging: false);
  PermissionSnapshot _permissions = const PermissionSnapshot();
  MediaPlaybackInfo _media = const MediaPlaybackInfo();

  List<ScheduleEvent> _tasks = [
    const ScheduleEvent(
      id: 'welcome_1',
      title: 'Deep focus session on StandBy Dock',
      timeLabel: 'Focus',
      isTask: true,
    ),
    const ScheduleEvent(
      id: 'welcome_2',
      title: 'Plan today’s occasions & reminders',
      timeLabel: 'Today',
      isTask: true,
    ),
  ];
  List<ScheduleEvent> _deviceCalendarEvents = const [];
  List<CalendarEntry> _customEvents = const [];
  List<AlarmItem> _alarms = [
    const AlarmItem(id: 1001, hour: 7, minute: 0, label: 'Morning Wake', enabled: false),
  ];

  // Pomodoro state
  PomodoroSettings _pomodoroSettings = const PomodoroSettings();
  PomodoroPhase _pomodoroPhase = PomodoroPhase.focus;
  int _pomodoroSessionIndex = 1;
  int _pomodoroRemainingSeconds = 25 * 60;
  bool _pomodoroRunning = false;
  int? _pomodoroEndEpochMs;
  int _pomodoroCompletedToday = 0;
  int _pomodoroFocusedMinutesToday = 0;
  String _pomodoroStatsDayKey = _dayKey(DateTime.now());
  String? _lastPomodoroNotice;
  List<PomodoroSessionLog> _pomodoroHistory = const [];

  // Ringing alarm overlay
  int? _ringingAlarmId;
  String? _ringingAlarmLabel;

  Timer? _tickTimer;
  Timer? _pollTimer;
  StreamSubscription<Map<dynamic, dynamic>>? _mediaSub;
  bool _disposed = false;

  // Getters
  int get themeIndex => _themeIndex;
  StandByTheme get theme => StandByTheme.byIndex(_themeIndex);
  int get clockFaceIndex => _clockFaceIndex;
  ClockFace get clockFace =>
      ClockFace.values[_clockFaceIndex.clamp(0, ClockFace.values.length - 1)];
  int get activeSlideIndex => _activeSlideIndex;
  bool get use24Hour => _use24Hour;
  bool get pixelShiftEnabled => _pixelShiftEnabled;
  bool get chargeAutoLaunch => _chargeAutoLaunch;
  int get slideshowIntervalSeconds => _slideshowIntervalSeconds;
  bool get alarmVibrateEnabled => _alarmVibrateEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  AlarmVibrationPattern get alarmVibrationPattern => _alarmVibrationPattern;
  int get vibrationIntensity => _vibrationIntensity;
  TimelineStyle get timelineStyle => _timelineStyle;

  DateTime get now => _now;
  BatterySnapshot get battery => _battery;
  PermissionSnapshot get permissions => _permissions;
  MediaPlaybackInfo get media => _media;
  bool get mediaPlaying => _media.isPlaying;

  List<ScheduleEvent> get tasks => List.unmodifiable(_tasks);
  List<CalendarEntry> get customEvents => List.unmodifiable(_customEvents);
  List<AlarmItem> get alarms => List.unmodifiable(_alarms);

  List<ScheduleEvent> get agendaItems {
    final todayCustom = _customEvents
        .where((e) => e.isOnDate(_now))
        .map(
          (e) => ScheduleEvent(
            id: 'custom_${e.id}',
            title: e.title,
            timeLabel: '${e.type.label} • ${e.formattedTime(use24Hour: _use24Hour)}',
            isTask: false,
            fromCalendar: true,
            startMillis: e.dateTime.millisecondsSinceEpoch,
          ),
        )
        .toList();
    return [...todayCustom, ..._deviceCalendarEvents, ..._tasks];
  }

  List<CalendarEntry> eventsForDate(DateTime date) {
    final list = _customEvents.where((e) => e.isOnDate(date)).toList();
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  PomodoroSettings get pomodoroSettings => _pomodoroSettings;
  PomodoroPhase get pomodoroPhase => _pomodoroPhase;
  int get pomodoroSessionIndex => _pomodoroSessionIndex;
  int get pomodoroRemainingSeconds => _pomodoroRemainingSeconds;
  bool get pomodoroRunning => _pomodoroRunning;
  int get pomodoroCompletedToday => _pomodoroCompletedToday;
  int get pomodoroFocusedMinutesToday => _pomodoroFocusedMinutesToday;
  String? get lastPomodoroNotice => _lastPomodoroNotice;

  int get pomodoroTotalSeconds =>
      _pomodoroSettings.durationSecondsFor(_pomodoroPhase);

  double get pomodoroProgress {
    final total = pomodoroTotalSeconds;
    if (total <= 0) return 0;
    return (1.0 - (_pomodoroRemainingSeconds / total)).clamp(0.0, 1.0);
  }

  String get pomodoroFormattedTime {
    final s = _pomodoroRemainingSeconds.clamp(0, 10800);
    final mins = s ~/ 60;
    final secs = s % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  ScheduleEvent? get activeFocusTask {
    for (final task in _tasks) {
      if (!task.completed) return task;
    }
    return null;
  }

  bool get isAlarmRinging => _ringingAlarmId != null;
  int? get ringingAlarmId => _ringingAlarmId;
  String get ringingAlarmLabel => _ringingAlarmLabel ?? 'Bedside Alarm';

  static String _dayKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> init() async {
    await _loadState();
    _ensureStatsDayCurrent();
    _recomputePomodoroClock();

    _mediaSub = _bridge.mediaEventStream().listen((event) {
      _media = MediaPlaybackInfo.fromMap(event, previous: _media);
      _safeNotify();
    });

    await refreshSystemState();

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      refreshSystemState();
    });
  }

  void _onTick() {
    _now = DateTime.now();
    _ensureStatsDayCurrent();
    if (_pomodoroRunning && _pomodoroEndEpochMs != null) {
      final remainingMs = _pomodoroEndEpochMs! - _now.millisecondsSinceEpoch;
      if (remainingMs <= 0) {
        _completeCurrentPomodoroPhase(autoTrigger: true);
      } else {
        _pomodoroRemainingSeconds = (remainingMs / 1000).ceil();
      }
    }
    _safeNotify();
  }

  void _recomputePomodoroClock() {
    if (_pomodoroRunning && _pomodoroEndEpochMs != null) {
      final remainingMs =
          _pomodoroEndEpochMs! - DateTime.now().millisecondsSinceEpoch;
      if (remainingMs <= 0) {
        _completeCurrentPomodoroPhase(autoTrigger: false);
      } else {
        _pomodoroRemainingSeconds = (remainingMs / 1000).ceil();
      }
    }
  }

  void _ensureStatsDayCurrent() {
    final today = _dayKey(_now);
    if (_pomodoroStatsDayKey != today) {
      _pomodoroStatsDayKey = today;
      _pomodoroCompletedToday = 0;
      _pomodoroFocusedMinutesToday = 0;
    }
  }

  Future<void> refreshSystemState() async {
    final bat = await _bridge.getBattery();
    final perms = await _bridge.getPermissions();
    _battery = bat;
    _permissions = perms;

    if (perms.notificationListenerGranted) {
      await _bridge.mediaRefresh();
    }

    if (perms.calendarGranted) {
      final raw = await _bridge.fetchCalendarEvents();
      _deviceCalendarEvents = raw.map((e) {
        return ScheduleEvent(
          id: 'cal_${e['id']}',
          title: (e['title'] as String?) ?? 'Event',
          timeLabel: (e['timeLabel'] as String?) ?? 'Today',
          isTask: false,
          completed: false,
          fromCalendar: true,
          startMillis: (e['startMillis'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    }

    final pending = await _bridge.consumePendingAlarmRing();
    if (pending != null) {
      _ringingAlarmId = (pending['id'] as num?)?.toInt() ?? 1001;
      _ringingAlarmLabel = (pending['label'] as String?) ?? 'Wake Up';
    }

    _safeNotify();
  }

  // Theme / layout controls
  void setThemeIndex(int index) {
    _themeIndex = index.clamp(0, StandByTheme.presets.length - 1);
    _persistState();
    _safeNotify();
  }

  void nextTheme() {
    setThemeIndex((_themeIndex + 1) % StandByTheme.presets.length);
  }

  void setClockFaceIndex(int index) {
    _clockFaceIndex = index.clamp(0, ClockFace.values.length - 1);
    _persistState();
    _safeNotify();
  }

  void setActiveSlideIndex(int index) {
    _activeSlideIndex = index.clamp(0, WidgetSlide.values.length - 1);
    _safeNotify();
  }

  void setUse24Hour(bool value) {
    _use24Hour = value;
    _persistState();
    _safeNotify();
  }

  void setPixelShiftEnabled(bool value) {
    _pixelShiftEnabled = value;
    _persistState();
    _safeNotify();
  }

  void setSlideshowIntervalSeconds(int seconds) {
    _slideshowIntervalSeconds = seconds.clamp(0, 300);
    _persistState();
    _safeNotify();
  }

  Future<void> setChargeAutoLaunch(bool value) async {
    _chargeAutoLaunch = value;
    await _bridge.setChargeAutoLaunch(value);
    await _persistState();
    _safeNotify();
  }

  void setTimelineStyle(TimelineStyle style) {
    _timelineStyle = style;
    _persistState();
    _safeNotify();
  }

  void cycleTimelineStyle() {
    final nextIdx = (_timelineStyle.index + 1) % TimelineStyle.values.length;
    setTimelineStyle(TimelineStyle.values[nextIdx]);
  }

  Future<void> requestPermission(String type) => _bridge.requestPermission(type);

  // Tasks
  void addTask(String title, {String timeLabel = 'Today'}) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    _tasks = [
      ..._tasks,
      ScheduleEvent(
        id: 'task_${DateTime.now().microsecondsSinceEpoch}',
        title: trimmed,
        timeLabel: timeLabel.trim().isEmpty ? 'Today' : timeLabel.trim(),
        isTask: true,
      ),
    ];
    _persistState();
    _safeNotify();
  }

  void updateTask(String id, String title, {String? timeLabel}) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    _tasks = _tasks.map((t) {
      if (t.id != id) return t;
      return t.copyWith(title: trimmed, timeLabel: timeLabel ?? t.timeLabel);
    }).toList();
    _persistState();
    _safeNotify();
  }

  void toggleTaskCompleted(String id) {
    _tasks = _tasks.map((t) {
      if (t.id != id) return t;
      return t.copyWith(completed: !t.completed);
    }).toList();
    _persistState();
    _safeNotify();
  }

  void removeTask(String id) {
    _tasks = _tasks.where((t) => t.id != id).toList();
    _persistState();
    _safeNotify();
  }

  // Calendar events, occasions, functions & reminders
  Future<void> addCalendarEntry(CalendarEntry entry) async {
    _customEvents = [..._customEvents, entry];
    await _syncReminder(entry);
    await _persistState();
    _safeNotify();
  }

  Future<void> updateCalendarEntry(CalendarEntry updated) async {
    _customEvents =
        _customEvents.map((e) => e.id == updated.id ? updated : e).toList();
    await _bridge.cancelReminder(updated.notificationId);
    await _syncReminder(updated);
    await _persistState();
    _safeNotify();
  }

  Future<void> removeCalendarEntry(String id) async {
    CalendarEntry? removed;
    for (final e in _customEvents) {
      if (e.id == id) {
        removed = e;
        break;
      }
    }
    _customEvents = _customEvents.where((e) => e.id != id).toList();
    if (removed != null) {
      await _bridge.cancelReminder(removed.notificationId);
    }
    await _persistState();
    _safeNotify();
  }

  Future<void> _syncReminder(CalendarEntry entry) async {
    final triggerAt = entry.reminderDateTime;
    if (triggerAt == null) return;
    final ms = triggerAt.millisecondsSinceEpoch;
    if (ms <= DateTime.now().millisecondsSinceEpoch) return;
    await _bridge.scheduleReminder(
      id: entry.notificationId,
      triggerAtMillis: ms,
      title: '${entry.type.label}: ${entry.title}',
      subtitle:
          '${entry.formattedTime(use24Hour: _use24Hour)}${entry.note.isNotEmpty ? ' • ${entry.note}' : ''}',
    );
  }

  // Alarms
  Future<void> addAlarm(int hour, int minute, String label) async {
    final id = 1000 + DateTime.now().millisecondsSinceEpoch % 80000;
    final alarm = AlarmItem(
      id: id,
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
      label: label.trim().isEmpty ? 'Bedside Alarm' : label.trim(),
      enabled: true,
    );
    _alarms = [..._alarms, alarm];
    await _bridge.scheduleAlarm(
      id: alarm.id,
      hour: alarm.hour,
      minute: alarm.minute,
      label: alarm.label,
    );
    await _persistState();
    _safeNotify();
  }

  Future<void> updateAlarm(AlarmItem updated) async {
    _alarms = _alarms.map((a) => a.id == updated.id ? updated : a).toList();
    if (updated.enabled) {
      await _bridge.scheduleAlarm(
        id: updated.id,
        hour: updated.hour,
        minute: updated.minute,
        label: updated.label,
      );
    } else {
      await _bridge.cancelAlarm(updated.id);
    }
    await _persistState();
    _safeNotify();
  }

  Future<void> toggleAlarm(int id) async {
    final idx = _alarms.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    await updateAlarm(_alarms[idx].copyWith(enabled: !_alarms[idx].enabled));
  }

  Future<void> removeAlarm(int id) async {
    _alarms = _alarms.where((a) => a.id != id).toList();
    await _bridge.cancelAlarm(id);
    await _persistState();
    _safeNotify();
  }

  Future<void> snoozeRingingAlarm() async {
    final id = _ringingAlarmId ?? 1001;
    final label = _ringingAlarmLabel ?? 'Bedside Alarm';
    _ringingAlarmId = null;
    _ringingAlarmLabel = null;
    await _bridge.stopAlarmAudio();
    await _bridge.snoozeAlarm(id: id, label: label);
    _safeNotify();
  }

  Future<void> dismissRingingAlarm() async {
    _ringingAlarmId = null;
    _ringingAlarmLabel = null;
    await _bridge.stopAlarmAudio();
    _safeNotify();
  }

  // Real MediaSession transport controls with AudioManager fallback
  Future<void> mediaPlayPause() async {
    _media = _media.copyWith(
      isPlaying: !_media.isPlaying,
      positionMs: _media.currentEstimatedPositionMs(),
      syncedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
    _safeNotify();
    await _bridge.mediaPlayPause();
  }

  Future<void> mediaNext() => _bridge.mediaNext();
  Future<void> mediaPrevious() => _bridge.mediaPrevious();
  Future<void> mediaRewind() => mediaSkipByMs(-10000);
  Future<void> mediaFastForward() => mediaSkipByMs(10000);
  Future<void> mediaRefresh() => _bridge.mediaRefresh();

  Future<void> mediaSeekTo(int positionMs) async {
    final clamped = _media.durationMs > 0
        ? positionMs.clamp(0, _media.durationMs)
        : positionMs.clamp(0, 1 << 30);
    _media = _media.copyWith(
      positionMs: clamped,
      syncedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
    _safeNotify();
    await _bridge.mediaSeekTo(clamped);
  }

  Future<void> mediaSkipByMs(int deltaMs) async {
    final base = _media.currentEstimatedPositionMs();
    final target = _media.durationMs > 0
        ? (base + deltaMs).clamp(0, _media.durationMs)
        : (base + deltaMs).clamp(0, 1 << 30);
    _media = _media.copyWith(
      positionMs: target,
      syncedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
    _safeNotify();
    await _bridge.mediaSkipByMs(deltaMs);
  }

  // Vibration motor controls
  void setAlarmVibrateEnabled(bool value) {
    _alarmVibrateEnabled = value;
    _syncVibrationConfig();
    _persistState();
    _safeNotify();
  }

  void setHapticsEnabled(bool value) {
    _hapticsEnabled = value;
    _syncVibrationConfig();
    _persistState();
    _safeNotify();
  }

  void setAlarmVibrationPattern(AlarmVibrationPattern pattern) {
    _alarmVibrationPattern = pattern;
    _syncVibrationConfig();
    _persistState();
    _safeNotify();
  }

  void setVibrationIntensity(int value) {
    _vibrationIntensity = value.clamp(40, 255);
    _syncVibrationConfig();
    _persistState();
    _safeNotify();
  }

  Future<void> _syncVibrationConfig() async {
    await _bridge.setVibrationConfig(
      alarmVibrate: _alarmVibrateEnabled,
      hapticsEnabled: _hapticsEnabled,
      pattern: _alarmVibrationPattern.key,
      intensity: _vibrationIntensity,
    );
  }

  Future<void> testVibration() => _bridge.testVibration(
        pattern: _alarmVibrationPattern.key,
        intensity: _vibrationIntensity,
      );

  Future<void> stopVibration() => _bridge.stopVibration();
  Future<void> hapticTap() => _bridge.hapticPulse(
        durationMs: 14,
        intensity: (_vibrationIntensity * 0.65).round().clamp(35, 220),
      );
  Future<void> shredHaptic() => _bridge.shredHaptic();
  Future<void> openExternalUrl(String url) => _bridge.openUrl(url);

  // Pomodoro controls
  void clearPomodoroNotice() {
    _lastPomodoroNotice = null;
    _safeNotify();
  }

  void togglePomodoroRun() {
    if (_pomodoroRunning) {
      pausePomodoro();
    } else {
      startPomodoro();
    }
  }

  void startPomodoro() {
    if (_pomodoroRunning) return;
    if (_pomodoroRemainingSeconds <= 0) {
      _pomodoroRemainingSeconds = pomodoroTotalSeconds;
    }
    _pomodoroRunning = true;
    _pomodoroEndEpochMs =
        DateTime.now().millisecondsSinceEpoch + (_pomodoroRemainingSeconds * 1000);
    _lastPomodoroNotice = null;
    _persistState();
    _safeNotify();
  }

  void pausePomodoro() {
    if (!_pomodoroRunning) return;
    if (_pomodoroEndEpochMs != null) {
      final remainingMs =
          _pomodoroEndEpochMs! - DateTime.now().millisecondsSinceEpoch;
      _pomodoroRemainingSeconds = (remainingMs / 1000).ceil().clamp(0, 10800);
    }
    _pomodoroRunning = false;
    _pomodoroEndEpochMs = null;
    _persistState();
    _safeNotify();
  }

  void resetPomodoro({bool resetCycle = false}) {
    _pomodoroRunning = false;
    _pomodoroEndEpochMs = null;
    if (resetCycle) {
      _pomodoroPhase = PomodoroPhase.focus;
      _pomodoroSessionIndex = 1;
    }
    _pomodoroRemainingSeconds = pomodoroTotalSeconds;
    _lastPomodoroNotice = null;
    _persistState();
    _safeNotify();
  }

  void skipPomodoroPhase() {
    _completeCurrentPomodoroPhase(autoTrigger: false, countAsCompleted: false);
  }

  void selectPomodoroPhase(PomodoroPhase phase) {
    _pomodoroRunning = false;
    _pomodoroEndEpochMs = null;
    _pomodoroPhase = phase;
    _pomodoroRemainingSeconds = _pomodoroSettings.durationSecondsFor(phase);
    _lastPomodoroNotice = null;
    _persistState();
    _safeNotify();
  }

  void updatePomodoroSettings(
    PomodoroSettings next, {
    bool applyDurationImmediately = true,
  }) {
    _pomodoroSettings = next;
    _pomodoroSessionIndex =
        _pomodoroSessionIndex.clamp(1, next.sessionsBeforeLongBreak);
    if (applyDurationImmediately && !_pomodoroRunning) {
      _pomodoroRemainingSeconds = next.durationSecondsFor(_pomodoroPhase);
    }
    _persistState();
    _safeNotify();
  }

  void applyPomodoroPreset(PomodoroPreset preset) {
    final next = _pomodoroSettings.copyWith(
      focusMinutes: preset.focusMinutes,
      shortBreakMinutes: preset.shortBreakMinutes,
      longBreakMinutes: preset.longBreakMinutes,
      sessionsBeforeLongBreak: preset.sessionsBeforeLongBreak,
    );
    _pomodoroSettings = next;
    _pomodoroRunning = false;
    _pomodoroEndEpochMs = null;
    _pomodoroPhase = PomodoroPhase.focus;
    _pomodoroSessionIndex = 1;
    _pomodoroRemainingSeconds = next.durationSecondsFor(PomodoroPhase.focus);
    _persistState();
    _safeNotify();
  }

  List<PomodoroSessionLog> get pomodoroHistory =>
      List.unmodifiable(_pomodoroHistory);

  void recordPomodoroLog(PomodoroSessionLog log) {
    _pomodoroHistory = [log, ..._pomodoroHistory];
    if (_pomodoroHistory.length > 500) {
      _pomodoroHistory = _pomodoroHistory.sublist(0, 500);
    }
    _persistHistory();
    _safeNotify();
  }

  Future<void> clearPomodoroHistory() async {
    _pomodoroHistory = const [];
    _pomodoroCompletedToday = 0;
    _pomodoroFocusedMinutesToday = 0;
    await _persistHistory();
    await _persistState();
    _safeNotify();
  }

  PomodoroStatsSummary pomodoroStats(PomodoroStatsRange range) {
    final now = _now;
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfWeek = startOfToday.subtract(const Duration(days: 6));

    bool inRange(DateTime ts) {
      switch (range) {
        case PomodoroStatsRange.today:
          return !ts.isBefore(startOfToday);
        case PomodoroStatsRange.thisWeek:
          return !ts.isBefore(startOfWeek);
        case PomodoroStatsRange.allTime:
          return true;
      }
    }

    int rounds = 0;
    int skipped = 0;
    int focusMinutes = 0;
    final hourly = List<int>.filled(24, 0);
    final weekly = List<int>.filled(7, 0);
    final heatmap = <String, int>{};
    final activeDays = <String>{};
    final filteredLogs = <PomodoroSessionLog>[];

    for (final log in _pomodoroHistory) {
      final ts = log.timestamp;
      final dayStr = _dayKey(ts);

      if (log.isFocus && log.completed) {
        heatmap[dayStr] = (heatmap[dayStr] ?? 0) + log.durationMinutes;
        activeDays.add(dayStr);
      }

      if (inRange(ts)) {
        filteredLogs.add(log);
        if (log.isFocus) {
          if (log.completed) {
            rounds += 1;
            focusMinutes += log.durationMinutes;
          } else {
            skipped += 1;
          }
        }
      }

      if (log.isFocus && log.completed && !ts.isBefore(startOfToday)) {
        hourly[ts.hour] += log.durationMinutes;
      }

      if (log.isFocus && log.completed && !ts.isBefore(startOfWeek)) {
        final logDate = DateTime(ts.year, ts.month, ts.day);
        final diff = logDate.difference(startOfWeek).inDays;
        if (diff >= 0 && diff < 7) {
          weekly[diff] += log.durationMinutes;
        }
      }
    }

    // Weekday short labels ending today
    const dayLetters = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weeklyLabels = List.generate(7, (i) {
      final d = startOfWeek.add(Duration(days: i));
      return dayLetters[(d.weekday - 1).clamp(0, 6)];
    });

    // Current & best streaks
    int currentStreak = 0;
    DateTime cursor = startOfToday;
    if (!activeDays.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (activeDays.contains(_dayKey(cursor))) {
      currentStreak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final sortedDays = activeDays.toList()..sort();
    int bestStreak = 0;
    int run = 0;
    DateTime? prevDate;
    for (final key in sortedDays) {
      final parts = key.split('-');
      if (parts.length != 3) continue;
      final d = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      if (prevDate != null && d.difference(prevDate).inDays == 1) {
        run += 1;
      } else {
        run = 1;
      }
      if (run > bestStreak) bestStreak = run;
      prevDate = d;
    }

    return PomodoroStatsSummary(
      rounds: rounds,
      skippedRounds: skipped,
      focusMinutes: focusMinutes,
      hourlyMinutes: hourly,
      weeklyMinutes: weekly,
      weeklyLabels: weeklyLabels,
      heatmapMinutes: heatmap,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      recentLogs: filteredLogs,
    );
  }

  void _completeCurrentPomodoroPhase({
    required bool autoTrigger,
    bool countAsCompleted = true,
  }) {
    final finishedPhase = _pomodoroPhase;
    final elapsedSec =
        (_pomodoroSettings.durationSecondsFor(finishedPhase) -
                _pomodoroRemainingSeconds)
            .clamp(0, 10800);
    final ts = DateTime.now().millisecondsSinceEpoch;
    final taskName = activeFocusTask?.title ?? '';

    if (countAsCompleted) {
      final mins = _pomodoroSettings.durationMinutesFor(finishedPhase);
      if (finishedPhase == PomodoroPhase.focus) {
        _ensureStatsDayCurrent();
        _pomodoroCompletedToday += 1;
        _pomodoroFocusedMinutesToday += mins;
      }
      _pomodoroHistory = [
        PomodoroSessionLog(
          id: 'pomo_$ts',
          completedAtEpochMs: ts,
          durationMinutes: mins,
          phase: finishedPhase,
          completed: true,
          taskTitle: taskName,
        ),
        ..._pomodoroHistory,
      ];
      if (_pomodoroHistory.length > 500) {
        _pomodoroHistory = _pomodoroHistory.sublist(0, 500);
      }
      _persistHistory();
    } else if (finishedPhase == PomodoroPhase.focus && elapsedSec >= 60) {
      _pomodoroHistory = [
        PomodoroSessionLog(
          id: 'pomo_skip_$ts',
          completedAtEpochMs: ts,
          durationMinutes: (elapsedSec / 60).round().clamp(1, 180),
          phase: finishedPhase,
          completed: false,
          taskTitle: taskName,
        ),
        ..._pomodoroHistory,
      ];
      _persistHistory();
    }

    if (finishedPhase == PomodoroPhase.focus) {
      if (_pomodoroSessionIndex >= _pomodoroSettings.sessionsBeforeLongBreak) {
        _pomodoroPhase = PomodoroPhase.longBreak;
      } else {
        _pomodoroPhase = PomodoroPhase.shortBreak;
      }
    } else if (finishedPhase == PomodoroPhase.longBreak) {
      _pomodoroPhase = PomodoroPhase.focus;
      _pomodoroSessionIndex = 1;
    } else {
      _pomodoroPhase = PomodoroPhase.focus;
      _pomodoroSessionIndex = (_pomodoroSessionIndex + 1)
          .clamp(1, _pomodoroSettings.sessionsBeforeLongBreak);
    }

    _pomodoroRemainingSeconds =
        _pomodoroSettings.durationSecondsFor(_pomodoroPhase);

    if (autoTrigger && _pomodoroSettings.autoAlternate) {
      _pomodoroRunning = true;
      _pomodoroEndEpochMs = DateTime.now().millisecondsSinceEpoch +
          (_pomodoroRemainingSeconds * 1000);
    } else {
      _pomodoroRunning = false;
      _pomodoroEndEpochMs = null;
    }

    if (autoTrigger) {
      _lastPomodoroNotice =
          '${finishedPhase.shortLabel} complete → ${_pomodoroPhase.label}';
      if (_pomodoroSettings.soundAndVibrate) {
        _bridge.playPomodoroChime();
      }
    }

    _persistState();
    _safeNotify();
  }

  Future<void> _persistHistory() async {
    final encoded = jsonEncode(_pomodoroHistory.map((e) => e.toJson()).toList());
    await _bridge.saveString(_historyStorageKey, encoded);
  }

  // Persistence
  Future<void> _loadState() async {
    final histRaw = await _bridge.loadString(_historyStorageKey);
    if (histRaw != null && histRaw.isNotEmpty) {
      try {
        final list = jsonDecode(histRaw);
        if (list is List) {
          _pomodoroHistory = list
              .whereType<Map>()
              .map((e) =>
                  PomodoroSessionLog.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }

    final raw = await _bridge.loadString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _themeIndex = (map['themeIndex'] as num?)?.toInt() ?? 0;
      _clockFaceIndex = (map['clockFaceIndex'] as num?)?.toInt() ?? 0;
      _use24Hour = (map['use24Hour'] as bool?) ?? false;
      _pixelShiftEnabled = (map['pixelShiftEnabled'] as bool?) ?? true;
      _chargeAutoLaunch = (map['chargeAutoLaunch'] as bool?) ?? true;
      _slideshowIntervalSeconds =
          (map['slideshowIntervalSeconds'] as num?)?.toInt() ?? 0;
      _alarmVibrateEnabled = (map['alarmVibrateEnabled'] as bool?) ?? true;
      _hapticsEnabled = (map['hapticsEnabled'] as bool?) ?? true;
      _alarmVibrationPattern = AlarmVibrationPatternInfo.fromKey(
        map['alarmVibrationPattern'] as String?,
      );
      _vibrationIntensity =
          ((map['vibrationIntensity'] as num?)?.toInt() ?? 200).clamp(40, 255);
      _timelineStyle = TimelineStyleInfo.fromKey(map['timelineStyle'] as String?);
      _syncVibrationConfig();
      await _bridge.setChargeAutoLaunch(_chargeAutoLaunch);

      final taskList = map['tasks'];
      if (taskList is List) {
        _tasks = taskList
            .whereType<Map>()
            .map((e) => ScheduleEvent.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      final eventList = map['customEvents'];
      if (eventList is List) {
        _customEvents = eventList
            .whereType<Map>()
            .map((e) => CalendarEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      final alarmList = map['alarms'];
      if (alarmList is List) {
        _alarms = alarmList
            .whereType<Map>()
            .map((e) => AlarmItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      final pomoMap = map['pomodoro'];
      if (pomoMap is Map) {
        final pm = Map<String, dynamic>.from(pomoMap);
        if (pm['settings'] is Map) {
          _pomodoroSettings = PomodoroSettings.fromJson(
            Map<String, dynamic>.from(pm['settings'] as Map),
          );
        }
        final phaseIdx = (pm['phaseIndex'] as num?)?.toInt() ?? 0;
        _pomodoroPhase = PomodoroPhase
            .values[phaseIdx.clamp(0, PomodoroPhase.values.length - 1)];
        _pomodoroSessionIndex = ((pm['sessionIndex'] as num?)?.toInt() ?? 1)
            .clamp(1, _pomodoroSettings.sessionsBeforeLongBreak);
        _pomodoroRemainingSeconds =
            (pm['remainingSeconds'] as num?)?.toInt() ?? pomodoroTotalSeconds;
        _pomodoroRunning = (pm['running'] as bool?) ?? false;
        _pomodoroEndEpochMs = (pm['endEpochMs'] as num?)?.toInt();
        _pomodoroCompletedToday = (pm['completedToday'] as num?)?.toInt() ?? 0;
        _pomodoroFocusedMinutesToday =
            (pm['focusedMinutesToday'] as num?)?.toInt() ?? 0;
        _pomodoroStatsDayKey =
            (pm['statsDayKey'] as String?) ?? _dayKey(DateTime.now());
      }
    } catch (_) {
      // Ignore corrupt saved state and fall back to defaults.
    }
  }

  Future<void> _persistState() async {
    final payload = {
      'themeIndex': _themeIndex,
      'clockFaceIndex': _clockFaceIndex,
      'use24Hour': _use24Hour,
      'pixelShiftEnabled': _pixelShiftEnabled,
      'chargeAutoLaunch': _chargeAutoLaunch,
      'slideshowIntervalSeconds': _slideshowIntervalSeconds,
      'alarmVibrateEnabled': _alarmVibrateEnabled,
      'hapticsEnabled': _hapticsEnabled,
      'alarmVibrationPattern': _alarmVibrationPattern.key,
      'vibrationIntensity': _vibrationIntensity,
      'timelineStyle': _timelineStyle.key,
      'tasks': _tasks.map((e) => e.toJson()).toList(),
      'customEvents': _customEvents.map((e) => e.toJson()).toList(),
      'alarms': _alarms.map((e) => e.toJson()).toList(),
      'pomodoro': {
        'settings': _pomodoroSettings.toJson(),
        'phaseIndex': _pomodoroPhase.index,
        'sessionIndex': _pomodoroSessionIndex,
        'remainingSeconds': _pomodoroRemainingSeconds,
        'running': _pomodoroRunning,
        'endEpochMs': _pomodoroEndEpochMs,
        'completedToday': _pomodoroCompletedToday,
        'focusedMinutesToday': _pomodoroFocusedMinutesToday,
        'statsDayKey': _pomodoroStatsDayKey,
      },
    };
    await _bridge.saveString(_storageKey, jsonEncode(payload));
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _tickTimer?.cancel();
    _pollTimer?.cancel();
    _mediaSub?.cancel();
    super.dispose();
  }
}
