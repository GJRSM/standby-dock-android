class AlarmItem {
  const AlarmItem({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.enabled,
  });

  final int id;
  final int hour;
  final int minute;
  final String label;
  final bool enabled;

  AlarmItem copyWith({
    int? id,
    int? hour,
    int? minute,
    String? label,
    bool? enabled,
  }) {
    return AlarmItem(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      enabled: enabled ?? this.enabled,
    );
  }

  String formatted({bool use24Hour = false}) {
    final m = minute.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${hour.toString().padLeft(2, '0')}:$m';
    }
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12:$m $period';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'label': label,
        'enabled': enabled,
      };

  factory AlarmItem.fromJson(Map<String, dynamic> json) => AlarmItem(
        id: (json['id'] as num?)?.toInt() ?? 1001,
        hour: (json['hour'] as num?)?.toInt() ?? 7,
        minute: (json['minute'] as num?)?.toInt() ?? 0,
        label: (json['label'] as String?) ?? 'Wake Up',
        enabled: (json['enabled'] as bool?) ?? false,
      );
}
