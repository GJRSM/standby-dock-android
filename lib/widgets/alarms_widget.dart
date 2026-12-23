import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../models/alarm_item.dart';
import 'glass_tap_scale.dart';
import 'liquid_glass_container.dart';
import 'shred_away_item.dart';

class AlarmsWidget extends StatefulWidget {
  const AlarmsWidget({
    super.key,
    required this.controller,
    this.overlayBarVisible = false,
  });

  final DockController controller;
  final bool overlayBarVisible;

  @override
  State<AlarmsWidget> createState() => _AlarmsWidgetState();
}

class _AlarmsWidgetState extends State<AlarmsWidget> {
  final Set<int> _shreddingIds = <int>{};

  void _shredAlarm(int id) {
    if (_shreddingIds.contains(id)) return;
    widget.controller.shredHaptic();
    setState(() => _shreddingIds.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = controller.theme;
    final alarms = controller.alarms;

    return LiquidGlassContainer(
      theme: theme,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.alarm_rounded, size: 15, color: theme.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'BEDSIDE ALARMS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: theme.accent,
                  ),
                ),
              ),
              // Quick Vibrate-with-Alarm toggle chip
              GlassTapScale(
                onTap: () {
                  controller.setAlarmVibrateEnabled(
                    !controller.alarmVibrateEnabled,
                  );
                  if (controller.alarmVibrateEnabled) {
                    controller.hapticTap();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: controller.alarmVibrateEnabled
                        ? theme.accent.withValues(alpha: 0.16)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: controller.alarmVibrateEnabled
                          ? theme.accent.withValues(alpha: 0.45)
                          : theme.surfaceBorder.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    controller.alarmVibrateEnabled
                        ? Icons.vibration_rounded
                        : Icons.notifications_off_outlined,
                    size: 14,
                    color: controller.alarmVibrateEnabled
                        ? theme.accent
                        : theme.secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GlassTapScale(
                onTap: () => _pickAlarm(context),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: theme.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(Icons.add_rounded, size: 16, color: theme.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: alarms.isEmpty
                ? Center(
                    child: Text(
                      'No bedside alarms scheduled',
                      style: TextStyle(
                        color: theme.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: EdgeInsets.zero,
                    itemCount: alarms.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final alarm = alarms[index];
                      return ShredAwayItem(
                        key: ValueKey('shred_alarm_${alarm.id}'),
                        shredding: _shreddingIds.contains(alarm.id),
                        stripColor: theme.surfaceBorder.withValues(alpha: 0.45),
                        accentColor: Colors.redAccent,
                        onShredComplete: () {
                          _shreddingIds.remove(alarm.id);
                          controller.removeAlarm(alarm.id);
                        },
                        child: GestureDetector(
                          onTap: () => _pickAlarm(context, existing: alarm),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: alarm.enabled
                                    ? theme.accent.withValues(alpha: 0.45)
                                    : theme.surfaceBorder.withValues(
                                        alpha: 0.3,
                                      ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alarm.formatted(
                                          use24Hour: controller.use24Hour,
                                        ),
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: alarm.enabled
                                              ? theme.primaryText
                                              : theme.secondaryText,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        alarm.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: theme.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _shredAlarm(alarm.id),
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16,
                                      color: theme.secondaryText.withValues(
                                        alpha: 0.78,
                                      ),
                                    ),
                                  ),
                                ),
                                Switch(
                                  activeThumbColor: theme.accent,
                                  value: alarm.enabled,
                                  onChanged: (_) {
                                    controller.hapticTap();
                                    controller.toggleAlarm(alarm.id);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 4),
          AnimatedOpacity(
            opacity: widget.overlayBarVisible ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Text(
              controller.alarmVibrateEnabled
                  ? 'VIBRATE: ${controller.alarmVibrationPattern.label.toUpperCase()} • TAP TO EDIT'
                  : 'VIBRATE: OFF • TAP TO EDIT',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                letterSpacing: 1.4,
                color: theme.secondaryText.withValues(alpha: 0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAlarm(BuildContext context, {AlarmItem? existing}) async {
    final controller = widget.controller;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: existing?.hour ?? 7,
        minute: existing?.minute ?? 0,
      ),
    );
    if (picked == null || !context.mounted) return;

    final labelCtrl = TextEditingController(
      text: existing?.label ?? 'Bedside Alarm',
    );
    final theme = controller.theme;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141820),
        title: Text(
          existing == null ? 'New Bedside Alarm' : 'Edit Bedside Alarm',
          style: TextStyle(color: theme.primaryText, fontSize: 16),
        ),
        content: TextField(
          controller: labelCtrl,
          style: TextStyle(color: theme.primaryText),
          decoration: InputDecoration(
            labelText: 'Alarm label',
            labelStyle: TextStyle(color: theme.secondaryText),
          ),
        ),
        actions: [
          if (existing != null)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _shredAlarm(existing.id);
              },
              child: const Text(
                'Shred',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.background,
            ),
            onPressed: () {
              if (existing == null) {
                controller.addAlarm(picked.hour, picked.minute, labelCtrl.text);
              } else {
                controller.updateAlarm(
                  existing.copyWith(
                    hour: picked.hour,
                    minute: picked.minute,
                    label: labelCtrl.text.trim().isEmpty
                        ? existing.label
                        : labelCtrl.text.trim(),
                    enabled: true,
                  ),
                );
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    labelCtrl.dispose();
  }
}
