enum CalendarEntryType {
  event,
  occasion,
  function,
  reminder,
}

extension CalendarEntryTypeInfo on CalendarEntryType {
  String get label {
    switch (this) {
      case CalendarEntryType.event:
        return 'Event';
      case CalendarEntryType.occasion:
        return 'Occasion';
      case CalendarEntryType.function:
        return 'Function';
      case CalendarEntryType.reminder:
        return 'Reminder';
    }
  }
}

class CalendarEntry {
  const CalendarEntry({
    required this.id,
    required this.notificationId,
    required this.title,
    required this.type,
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.minute,
    this.reminderMinutesBefore,
    this.note = '',
  });

  final String id;
  final int notificationId;
  final String title;
  final CalendarEntryType type;
  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int? reminderMinutesBefore; // null = no reminder, 0 = at time, 15, 60, 1440
  final String note;

  DateTime get dateTime => DateTime(year, month, day, hour, minute);

  DateTime? get reminderDateTime {
    final before = reminderMinutesBefore;
    if (before == null) return null;
    return dateTime.subtract(Duration(minutes: before));
  }

  bool isOnDate(DateTime date) =>
      year == date.year && month == date.month && day == date.day;

  String formattedTime({bool use24Hour = false}) {
    final m = minute.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${hour.toString().padLeft(2, '0')}:$m';
    }
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12:$m $period';
  }

  String get reminderLabel {
    final before = reminderMinutesBefore;
    if (before == null) return 'Off';
    if (before == 0) return 'At time';
    if (before == 15) return '15m before';
    if (before == 60) return '1h before';
    if (before == 1440) return '1d before';
    return '${before}m before';
  }

  CalendarEntry copyWith({
    String? id,
    int? notificationId,
    String? title,
    CalendarEntryType? type,
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? reminderMinutesBefore,
    bool clearReminder = false,
    String? note,
  }) {
    return CalendarEntry(
      id: id ?? this.id,
      notificationId: notificationId ?? this.notificationId,
      title: title ?? this.title,
      type: type ?? this.type,
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      reminderMinutesBefore: clearReminder
          ? null
          : (reminderMinutesBefore ?? this.reminderMinutesBefore),
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'notificationId': notificationId,
        'title': title,
        'typeIndex': type.index,
        'year': year,
        'month': month,
        'day': day,
        'hour': hour,
        'minute': minute,
        'reminderMinutesBefore': reminderMinutesBefore,
        'note': note,
      };

  factory CalendarEntry.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final idx = (json['typeIndex'] as num?)?.toInt() ?? 0;
    return CalendarEntry(
      id: (json['id'] as String?) ?? 'ev_${now.microsecondsSinceEpoch}',
      notificationId: (json['notificationId'] as num?)?.toInt() ?? 5100,
      title: (json['title'] as String?) ?? 'Event',
      type: CalendarEntryType
          .values[idx.clamp(0, CalendarEntryType.values.length - 1)],
      year: (json['year'] as num?)?.toInt() ?? now.year,
      month: (json['month'] as num?)?.toInt() ?? now.month,
      day: (json['day'] as num?)?.toInt() ?? now.day,
      hour: (json['hour'] as num?)?.toInt() ?? 9,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      reminderMinutesBefore: (json['reminderMinutesBefore'] as num?)?.toInt(),
      note: (json['note'] as String?) ?? '',
    );
  }
}
