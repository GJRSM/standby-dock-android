enum PomodoroPhase {
  focus,
  shortBreak,
  longBreak,
}

extension PomodoroPhaseInfo on PomodoroPhase {
  String get label {
    switch (this) {
      case PomodoroPhase.focus:
        return 'FOCUS';
      case PomodoroPhase.shortBreak:
        return 'SHORT BREAK';
      case PomodoroPhase.longBreak:
        return 'LONG BREAK';
    }
  }

  String get shortLabel {
    switch (this) {
      case PomodoroPhase.focus:
        return 'Focus';
      case PomodoroPhase.shortBreak:
        return 'Break';
      case PomodoroPhase.longBreak:
        return 'Long';
    }
  }
}

class PomodoroPreset {
  const PomodoroPreset({
    required this.name,
    required this.focusMinutes,
    required this.shortBreakMinutes,
    required this.longBreakMinutes,
    required this.sessionsBeforeLongBreak,
  });

  final String name;
  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int sessionsBeforeLongBreak;

  String get summary =>
      '$focusMinutes / $shortBreakMinutes / $longBreakMinutes min • ${sessionsBeforeLongBreak}x';

  static const List<PomodoroPreset> defaults = [
    PomodoroPreset(
      name: 'Classic',
      focusMinutes: 25,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
      sessionsBeforeLongBreak: 4,
    ),
    PomodoroPreset(
      name: 'Deep Work',
      focusMinutes: 50,
      shortBreakMinutes: 10,
      longBreakMinutes: 25,
      sessionsBeforeLongBreak: 3,
    ),
    PomodoroPreset(
      name: 'Sprint',
      focusMinutes: 15,
      shortBreakMinutes: 3,
      longBreakMinutes: 10,
      sessionsBeforeLongBreak: 4,
    ),
    PomodoroPreset(
      name: 'Study',
      focusMinutes: 40,
      shortBreakMinutes: 8,
      longBreakMinutes: 20,
      sessionsBeforeLongBreak: 3,
    ),
  ];
}

class PomodoroSettings {
  const PomodoroSettings({
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.sessionsBeforeLongBreak = 4,
    this.autoAlternate = true,
    this.soundAndVibrate = true,
    this.pinSlideWhileRunning = true,
  });

  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int sessionsBeforeLongBreak;
  final bool autoAlternate;
  final bool soundAndVibrate;
  final bool pinSlideWhileRunning;

  int durationMinutesFor(PomodoroPhase phase) {
    switch (phase) {
      case PomodoroPhase.focus:
        return focusMinutes;
      case PomodoroPhase.shortBreak:
        return shortBreakMinutes;
      case PomodoroPhase.longBreak:
        return longBreakMinutes;
    }
  }

  int durationSecondsFor(PomodoroPhase phase) =>
      durationMinutesFor(phase).clamp(1, 180) * 60;

  PomodoroSettings copyWith({
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
    bool? autoAlternate,
    bool? soundAndVibrate,
    bool? pinSlideWhileRunning,
  }) {
    return PomodoroSettings(
      focusMinutes: (focusMinutes ?? this.focusMinutes).clamp(1, 120),
      shortBreakMinutes: (shortBreakMinutes ?? this.shortBreakMinutes).clamp(1, 45),
      longBreakMinutes: (longBreakMinutes ?? this.longBreakMinutes).clamp(5, 90),
      sessionsBeforeLongBreak:
          (sessionsBeforeLongBreak ?? this.sessionsBeforeLongBreak).clamp(2, 8),
      autoAlternate: autoAlternate ?? this.autoAlternate,
      soundAndVibrate: soundAndVibrate ?? this.soundAndVibrate,
      pinSlideWhileRunning: pinSlideWhileRunning ?? this.pinSlideWhileRunning,
    );
  }

  Map<String, dynamic> toJson() => {
        'focusMinutes': focusMinutes,
        'shortBreakMinutes': shortBreakMinutes,
        'longBreakMinutes': longBreakMinutes,
        'sessionsBeforeLongBreak': sessionsBeforeLongBreak,
        'autoAlternate': autoAlternate,
        'soundAndVibrate': soundAndVibrate,
        'pinSlideWhileRunning': pinSlideWhileRunning,
      };

  factory PomodoroSettings.fromJson(Map<String, dynamic> json) =>
      PomodoroSettings(
        focusMinutes: ((json['focusMinutes'] as num?)?.toInt() ?? 25).clamp(1, 120),
        shortBreakMinutes:
            ((json['shortBreakMinutes'] as num?)?.toInt() ?? 5).clamp(1, 45),
        longBreakMinutes:
            ((json['longBreakMinutes'] as num?)?.toInt() ?? 15).clamp(5, 90),
        sessionsBeforeLongBreak:
            ((json['sessionsBeforeLongBreak'] as num?)?.toInt() ?? 4).clamp(2, 8),
        autoAlternate: (json['autoAlternate'] as bool?) ?? true,
        soundAndVibrate: (json['soundAndVibrate'] as bool?) ?? true,
        pinSlideWhileRunning: (json['pinSlideWhileRunning'] as bool?) ?? true,
      );
}

enum PomodoroStatsRange {
  today,
  thisWeek,
  allTime,
}

extension PomodoroStatsRangeInfo on PomodoroStatsRange {
  String get label {
    switch (this) {
      case PomodoroStatsRange.today:
        return 'TODAY';
      case PomodoroStatsRange.thisWeek:
        return 'THIS WEEK';
      case PomodoroStatsRange.allTime:
        return 'ALL TIME';
    }
  }
}

class PomodoroSessionLog {
  const PomodoroSessionLog({
    required this.id,
    required this.completedAtEpochMs,
    required this.durationMinutes,
    required this.phase,
    required this.completed,
    this.taskTitle = '',
  });

  final String id;
  final int completedAtEpochMs;
  final int durationMinutes;
  final PomodoroPhase phase;
  final bool completed;
  final String taskTitle;

  DateTime get timestamp =>
      DateTime.fromMillisecondsSinceEpoch(completedAtEpochMs);

  bool get isFocus => phase == PomodoroPhase.focus;

  Map<String, dynamic> toJson() => {
        'id': id,
        'completedAtEpochMs': completedAtEpochMs,
        'durationMinutes': durationMinutes,
        'phaseIndex': phase.index,
        'completed': completed,
        'taskTitle': taskTitle,
      };

  factory PomodoroSessionLog.fromJson(Map<String, dynamic> json) {
    final idx = (json['phaseIndex'] as num?)?.toInt() ?? 0;
    return PomodoroSessionLog(
      id: (json['id'] as String?) ?? 'log_${json['completedAtEpochMs'] ?? 0}',
      completedAtEpochMs: (json['completedAtEpochMs'] as num?)?.toInt() ?? 0,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      phase: PomodoroPhase
          .values[idx.clamp(0, PomodoroPhase.values.length - 1)],
      completed: (json['completed'] as bool?) ?? true,
      taskTitle: (json['taskTitle'] as String?) ?? '',
    );
  }
}

class PomodoroStatsSummary {
  const PomodoroStatsSummary({
    required this.rounds,
    required this.skippedRounds,
    required this.focusMinutes,
    required this.hourlyMinutes,
    required this.weeklyMinutes,
    required this.weeklyLabels,
    required this.heatmapMinutes,
    required this.currentStreak,
    required this.bestStreak,
    required this.recentLogs,
  });

  final int rounds;
  final int skippedRounds;
  final int focusMinutes;
  final List<int> hourlyMinutes; // 24 entries (0..23)
  final List<int> weeklyMinutes; // 7 entries ending today
  final List<String> weeklyLabels; // 7 short day names
  final Map<String, int> heatmapMinutes; // yyyy-MM-dd -> focus minutes
  final int currentStreak;
  final int bestStreak;
  final List<PomodoroSessionLog> recentLogs;

  int? get completionPercent {
    final total = rounds + skippedRounds;
    if (total <= 0) return null;
    return ((rounds / total) * 100).round().clamp(0, 100);
  }

  String get formattedFocusTime {
    if (focusMinutes <= 0) return '0m';
    final h = focusMinutes ~/ 60;
    final m = focusMinutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}

