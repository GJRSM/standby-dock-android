import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../core/theme_presets.dart';
import '../models/calendar_entry.dart';
import 'glass_tap_scale.dart';
import 'liquid_glass_container.dart';
import 'shred_away_item.dart';

Color _entryTypeColor(StandByTheme theme, CalendarEntryType type) {
  switch (type) {
    case CalendarEntryType.event:
      return theme.accent;
    case CalendarEntryType.occasion:
      return theme.accentSecondary;
    case CalendarEntryType.function:
      return theme.longBreakAccent;
    case CalendarEntryType.reminder:
      return theme.breakAccent;
  }
}

class CalendarWidget extends StatefulWidget {
  const CalendarWidget({
    super.key,
    required this.controller,
    this.overlayBarVisible = false,
  });

  final DockController controller;
  final bool overlayBarVisible;

  @override
  State<CalendarWidget> createState() => _CalendarWidgetState();
}

class _CalendarWidgetState extends State<CalendarWidget> {
  late int _year;
  late int _month;

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    final now = widget.controller.now;
    _year = now.year;
    _month = now.month;
  }

  void _shiftMonth(int delta) {
    widget.controller.hapticTap();
    setState(() {
      final d = DateTime(_year, _month + delta, 1);
      _year = d.year;
      _month = d.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = controller.theme;
    final now = controller.now;

    final firstOfMonth = DateTime(_year, _month, 1);
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1;
    final rowCount = ((leadingEmpty + daysInMonth) / 7).ceil();

    final todayEvents = controller.eventsForDate(now);

    return LiquidGlassContainer(
      theme: theme,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Month switcher + Add Event button
          Row(
            children: [
              GlassTapScale(
                onTap: () => _shiftMonth(-1),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: theme.secondaryText,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_month - 1]} $_year',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: theme.primaryText,
                  ),
                ),
              ),
              GlassTapScale(
                onTap: () => _shiftMonth(1),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GlassTapScale(
                onTap: () => _openDaySheet(
                  context,
                  DateTime(_year, _month, now.day.clamp(1, daysInMonth)),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: theme.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 14, color: theme.accent),
                      const SizedBox(width: 3),
                      Text(
                        'Event',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: theme.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: _weekdays
                .map(
                  (d) => Expanded(
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: theme.secondaryText.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Column(
              children: List.generate(rowCount, (row) {
                return Expanded(
                  child: Row(
                    children: List.generate(7, (col) {
                      final dayNum = row * 7 + col - leadingEmpty + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const Expanded(child: SizedBox());
                      }
                      final cellDate = DateTime(_year, _month, dayNum);
                      final isToday =
                          cellDate.year == now.year &&
                          cellDate.month == now.month &&
                          cellDate.day == now.day;
                      final entries = controller.eventsForDate(cellDate);

                      return Expanded(
                        child: GlassTapScale(
                          onTap: () => _openDaySheet(context, cellDate),
                          pressedScale: 0.88,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: isToday
                                    ? BoxDecoration(
                                        color: theme.accent,
                                        shape: BoxShape.circle,
                                      )
                                    : null,
                                child: Text(
                                  '$dayNum',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isToday || entries.isNotEmpty
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isToday
                                        ? theme.background
                                        : theme.primaryText,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 5,
                                child: entries.isEmpty
                                    ? null
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: entries.take(3).map((e) {
                                          return Container(
                                            width: 4,
                                            height: 4,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _entryTypeColor(
                                                theme,
                                                e.type,
                                              ),
                                              shape: BoxShape.circle,
                                            ),
                                          );
                                        }).toList(),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 4),
          // Subtle bottom hint / next event today (fades smoothly while floating bar is shown)
          IgnorePointer(
            ignoring: widget.overlayBarVisible,
            child: AnimatedOpacity(
              opacity: widget.overlayBarVisible ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: GestureDetector(
                onTap: () => _openDaySheet(
                  context,
                  DateTime(now.year, now.month, now.day),
                ),
                child: Text(
                  todayEvents.isNotEmpty
                      ? 'Today: ${todayEvents.first.title} • ${todayEvents.first.formattedTime(use24Hour: controller.use24Hour)}'
                      : 'Tap any date to add events, occasions & reminders',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: todayEvents.isNotEmpty
                        ? theme.accentSecondary
                        : theme.secondaryText.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDaySheet(BuildContext context, DateTime date) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _CalendarDaySheet(controller: widget.controller, date: date),
    );
  }
}

class _CalendarDaySheet extends StatefulWidget {
  const _CalendarDaySheet({required this.controller, required this.date});

  final DockController controller;
  final DateTime date;

  @override
  State<_CalendarDaySheet> createState() => _CalendarDaySheetState();
}

class _CalendarDaySheetState extends State<_CalendarDaySheet> {
  final Set<String> _shreddingIds = <String>{};

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final theme = controller.theme;
        final entries = controller.eventsForDate(widget.date);

        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: theme.surfaceBorder),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.event_note_rounded,
                      color: theme.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_months[widget.date.month - 1]} ${widget.date.day}, ${widget.date.year}',
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryText,
                        ),
                      ),
                    ),
                    GlassTapScale(
                      onTap: () => _openEditor(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: theme.accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '+ Add',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: theme.background,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Nothing scheduled yet — add an event, occasion, function, or reminder.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final entry = entries[idx];
                        final color = _entryTypeColor(theme, entry.type);
                        return ShredAwayItem(
                          key: ValueKey('shred_cal_${entry.id}'),
                          shredding: _shreddingIds.contains(entry.id),
                          stripColor: theme.secondaryText,
                          accentColor: color,
                          onShredComplete: () {
                            _shreddingIds.remove(entry.id);
                            controller.removeCalendarEntry(entry.id);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: color.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.title,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: theme.primaryText,
                                        ),
                                      ),
                                      Text(
                                        '${entry.type.label} • ${entry.formattedTime(use24Hour: controller.use24Hour)} • Reminder: ${entry.reminderLabel}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: theme.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    controller.shredHaptic();
                                    setState(() => _shreddingIds.add(entry.id));
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: theme.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openEditor(BuildContext context) async {
    final controller = widget.controller;
    final theme = controller.theme;
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    CalendarEntryType selectedType = CalendarEntryType.event;
    TimeOfDay selectedTime = const TimeOfDay(hour: 10, minute: 0);
    int? reminderBefore = 15; // default 15 min before

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              backgroundColor: theme.surface,
              title: Text(
                'Add to Calendar',
                style: TextStyle(
                  fontFamily: 'serif',
                  color: theme.primaryText,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      autofocus: true,
                      style: TextStyle(color: theme.primaryText),
                      decoration: InputDecoration(
                        labelText: 'Title (e.g., Birthday, Meeting, Dinner)',
                        labelStyle: TextStyle(color: theme.secondaryText),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: CalendarEntryType.values.map((t) {
                        final active = t == selectedType;
                        final c = _entryTypeColor(theme, t);
                        return ChoiceChip(
                          label: Text(t.label),
                          selected: active,
                          selectedColor: c.withValues(alpha: 0.25),
                          labelStyle: TextStyle(
                            fontSize: 11.5,
                            color: active
                                ? theme.primaryText
                                : theme.secondaryText,
                          ),
                          onSelected: (_) => setLocal(() => selectedType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: selectedTime,
                            );
                            if (picked != null) {
                              setLocal(() => selectedTime = picked);
                            }
                          },
                          icon: Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: theme.accent,
                          ),
                          label: Text(
                            selectedTime.format(ctx),
                            style: TextStyle(color: theme.primaryText),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Reminder Notification',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: theme.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          <int?, String>{
                            null: 'Off',
                            0: 'At time',
                            15: '15m before',
                            60: '1h before',
                            1440: '1d before',
                          }.entries.map((kv) {
                            final selected = reminderBefore == kv.key;
                            return ChoiceChip(
                              label: Text(kv.value),
                              selected: selected,
                              selectedColor: theme.accent.withValues(
                                alpha: 0.24,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 11,
                                color: selected
                                    ? theme.primaryText
                                    : theme.secondaryText,
                              ),
                              onSelected: (_) =>
                                  setLocal(() => reminderBefore = kv.key),
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteCtrl,
                      style: TextStyle(color: theme.primaryText),
                      decoration: InputDecoration(
                        labelText: 'Note (optional)',
                        labelStyle: TextStyle(color: theme.secondaryText),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: theme.secondaryText),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.accent,
                    foregroundColor: theme.background,
                  ),
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    final nowMs = DateTime.now().millisecondsSinceEpoch;
                    controller.addCalendarEntry(
                      CalendarEntry(
                        id: 'ev_$nowMs',
                        notificationId: 5000 + (nowMs % 40000),
                        title: title,
                        type: selectedType,
                        year: widget.date.year,
                        month: widget.date.month,
                        day: widget.date.day,
                        hour: selectedTime.hour,
                        minute: selectedTime.minute,
                        reminderMinutesBefore: reminderBefore,
                        note: noteCtrl.text.trim(),
                      ),
                    );
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    titleCtrl.dispose();
    noteCtrl.dispose();
  }
}
