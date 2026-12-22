class ScheduleEvent {
  const ScheduleEvent({
    required this.id,
    required this.title,
    required this.timeLabel,
    this.isTask = false,
    this.completed = false,
    this.fromCalendar = false,
    this.startMillis = 0,
  });

  final String id;
  final String title;
  final String timeLabel;
  final bool isTask;
  final bool completed;
  final bool fromCalendar;
  final int startMillis;

  ScheduleEvent copyWith({
    String? id,
    String? title,
    String? timeLabel,
    bool? isTask,
    bool? completed,
    bool? fromCalendar,
    int? startMillis,
  }) {
    return ScheduleEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      timeLabel: timeLabel ?? this.timeLabel,
      isTask: isTask ?? this.isTask,
      completed: completed ?? this.completed,
      fromCalendar: fromCalendar ?? this.fromCalendar,
      startMillis: startMillis ?? this.startMillis,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'timeLabel': timeLabel,
        'isTask': isTask,
        'completed': completed,
        'fromCalendar': fromCalendar,
        'startMillis': startMillis,
      };

  factory ScheduleEvent.fromJson(Map<String, dynamic> json) => ScheduleEvent(
        id: (json['id'] as String?) ?? 'task_${DateTime.now().microsecondsSinceEpoch}',
        title: (json['title'] as String?) ?? '',
        timeLabel: (json['timeLabel'] as String?) ?? 'Today',
        isTask: (json['isTask'] as bool?) ?? true,
        completed: (json['completed'] as bool?) ?? false,
        fromCalendar: (json['fromCalendar'] as bool?) ?? false,
        startMillis: (json['startMillis'] as num?)?.toInt() ?? 0,
      );
}
