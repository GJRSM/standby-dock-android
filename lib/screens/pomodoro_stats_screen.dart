import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../core/theme_presets.dart';
import '../models/pomodoro_state.dart';
import '../widgets/ambient_prism_mesh.dart';
import '../widgets/glass_tap_scale.dart';
import '../widgets/pomodoro_widget.dart';

class PomodoroStatsScreen extends StatefulWidget {
  const PomodoroStatsScreen({
    super.key,
    required this.controller,
  });

  final DockController controller;

  @override
  State<PomodoroStatsScreen> createState() => _PomodoroStatsScreenState();
}

class _PomodoroStatsScreenState extends State<PomodoroStatsScreen> {
  PomodoroStatsRange _range = PomodoroStatsRange.today;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final theme = controller.theme;
        final stats = controller.pomodoroStats(_range);
        final completionText =
            stats.completionPercent == null ? '—' : '${stats.completionPercent}%';

        return Scaffold(
          backgroundColor: theme.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              AmbientPrismMesh(theme: theme),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Header
                      Row(
                        children: [
                          const SizedBox(width: 68),
                          Expanded(
                            child: Text(
                              'STATISTICS',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.8,
                                color: theme.primaryText,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 68,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (controller.pomodoroHistory.isNotEmpty)
                                  GlassTapScale(
                                    onTap: () => _confirmClear(context),
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.delete_sweep_outlined,
                                        size: 18,
                                        color: theme.secondaryText,
                                      ),
                                    ),
                                  ),
                                GlassTapScale(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 21,
                                      color: theme.primaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Underline Range Tabs (TODAY / THIS WEEK / ALL TIME)
                      Row(
                        children: PomodoroStatsRange.values.map((r) {
                          final selected = r == _range;
                          return Padding(
                            padding: const EdgeInsets.only(right: 22),
                            child: GlassTapScale(
                              onTap: () {
                                controller.hapticTap();
                                setState(() => _range = r);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Text(
                                      r.label,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        letterSpacing: 1.4,
                                        color: selected
                                            ? theme.accent
                                            : theme.secondaryText,
                                      ),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                    height: 2.2,
                                    width: selected ? 48 : 0,
                                    decoration: BoxDecoration(
                                      color: theme.accent,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      // Hero KPI Row with vertical hairline dividers
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: theme.surface.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.surfaceBorder.withValues(alpha: 0.65),
                          ),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _KpiColumn(
                                  label: 'ROUNDS',
                                  value: '${stats.rounds}',
                                  theme: theme,
                                ),
                              ),
                              VerticalDivider(
                                color: theme.surfaceBorder.withValues(alpha: 0.5),
                                width: 1,
                                indent: 6,
                                endIndent: 6,
                              ),
                              Expanded(
                                child: _KpiColumn(
                                  label: 'FOCUS TIME',
                                  value: stats.formattedFocusTime,
                                  theme: theme,
                                  accentValue: true,
                                ),
                              ),
                              VerticalDivider(
                                color: theme.surfaceBorder.withValues(alpha: 0.5),
                                width: 1,
                                indent: 6,
                                endIndent: 6,
                              ),
                              Expanded(
                                child: _KpiColumn(
                                  label: 'COMPLETION',
                                  value: completionText,
                                  theme: theme,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Main Chart + Activity Sheet
                      Expanded(
                        child: ListView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: EdgeInsets.zero,
                          children: [
                            _ChartSection(
                              range: _range,
                              stats: stats,
                              theme: theme,
                            ),
                            const SizedBox(height: 16),
                            // Activity ledger header
                            Row(
                              children: [
                                Text(
                                  'ACTIVITY LOG',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.8,
                                    color: theme.secondaryText,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  stats.recentLogs.isEmpty
                                      ? '0 entries'
                                      : '${stats.recentLogs.length} recent',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: theme.secondaryText
                                        .withValues(alpha: 0.72),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (stats.recentLogs.isEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.surface.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: theme.surfaceBorder
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  'Complete a focus round to record your progress sheet here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.secondaryText,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              )
                            else
                              ...stats.recentLogs.take(25).map((log) {
                                final c = pomodoroPhaseColor(theme, log.phase);
                                final ts = log.timestamp;
                                final h = controller.use24Hour
                                    ? ts.hour.toString().padLeft(2, '0')
                                    : (ts.hour % 12 == 0 ? 12 : ts.hour % 12)
                                        .toString();
                                final m = ts.minute.toString().padLeft(2, '0');
                                final suffix = controller.use24Hour
                                    ? ''
                                    : (ts.hour >= 12 ? ' PM' : ' AM');
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 7),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.surface.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: theme.surfaceBorder
                                          .withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: log.completed
                                              ? c
                                              : theme.secondaryText,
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
                                              log.taskTitle.isNotEmpty
                                                  ? log.taskTitle
                                                  : log.phase.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: theme.primaryText,
                                              ),
                                            ),
                                            Text(
                                              '${ts.month}/${ts.day} • $h:$m$suffix • ${log.completed ? 'Completed' : 'Skipped'}',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: theme.secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${log.durationMinutes}m',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: log.completed
                                              ? c
                                              : theme.secondaryText,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final theme = widget.controller.theme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text(
          'Clear Activity History?',
          style: TextStyle(color: theme.primaryText, fontSize: 16),
        ),
        content: Text(
          'This removes all recorded Pomodoro rounds and statistics from this device.',
          style: TextStyle(color: theme.secondaryText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.controller.shredHaptic();
      await widget.controller.clearPomodoroHistory();
    }
  }
}

class _KpiColumn extends StatelessWidget {
  const _KpiColumn({
    required this.label,
    required this.value,
    required this.theme,
    this.accentValue = false,
  });

  final String label;
  final String value;
  final StandByTheme theme;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
            color: theme.secondaryText,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: accentValue ? theme.accent : theme.primaryText,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ChartSection extends StatelessWidget {
  const _ChartSection({
    required this.range,
    required this.stats,
    required this.theme,
  });

  final PomodoroStatsRange range;
  final PomodoroStatsSummary stats;
  final StandByTheme theme;

  @override
  Widget build(BuildContext context) {
    switch (range) {
      case PomodoroStatsRange.today:
        final hasData = stats.hourlyMinutes.any((m) => m > 0);
        return _buildCard(
          title: 'SESSIONS BY HOUR',
          subtitle: hasData ? 'Today’s focus distribution' : 'No sessions recorded today',
          child: SizedBox(
            height: 92,
            child: CustomPaint(
              painter: _HourlyChartPainter(
                values: stats.hourlyMinutes,
                accent: theme.accent,
                trackColor: theme.surfaceBorder.withValues(alpha: 0.45),
                labelColor: theme.secondaryText,
                currentHour: DateTime.now().hour,
              ),
              size: Size.infinite,
            ),
          ),
        );
      case PomodoroStatsRange.thisWeek:
        final hasData = stats.weeklyMinutes.any((m) => m > 0);
        final avg = stats.weeklyMinutes.fold<int>(0, (a, b) => a + b) ~/ 7;
        return _buildCard(
          title: 'LAST 7 DAYS',
          subtitle: hasData ? 'Avg ${avg}m / day' : 'No sessions this week',
          child: SizedBox(
            height: 102,
            child: _WeeklyBars(
              minutes: stats.weeklyMinutes,
              labels: stats.weeklyLabels,
              theme: theme,
            ),
          ),
        );
      case PomodoroStatsRange.allTime:
        return _buildCard(
          title: 'CONSISTENCY HEATMAP',
          subtitle:
              'Streak: ${stats.currentStreak}d • Best: ${stats.bestStreak}d',
          child: _HeatmapGrid(
            heatmapMinutes: stats.heatmapMinutes,
            theme: theme,
          ),
        );
    }
  }

  Widget _buildCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.surfaceBorder.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                  color: theme.primaryText.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontStyle: FontStyle.italic,
                    color: theme.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _HourlyChartPainter extends CustomPainter {
  _HourlyChartPainter({
    required this.values,
    required this.accent,
    required this.trackColor,
    required this.labelColor,
    required this.currentHour,
  });

  final List<int> values;
  final Color accent;
  final Color trackColor;
  final Color labelColor;
  final int currentHour;

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = values.fold<int>(25, math.max);
    final baselineY = size.height - 18;
    final chartH = baselineY - 6;
    final slot = size.width / 24;
    final barW = (slot * 0.56).clamp(3.0, 12.0);

    // Baseline
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      Paint()
        ..color = trackColor
        ..strokeWidth = 1.0,
    );

    for (int h = 0; h < 24; h++) {
      final v = h < values.length ? values[h] : 0;
      final x = h * slot + (slot - barW) / 2;
      if (v > 0) {
        final barH = ((v / maxVal) * chartH).clamp(6.0, chartH);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, baselineY - barH, barW, barH),
            const Radius.circular(3),
          ),
          Paint()..color = h == currentHour ? accent : accent.withValues(alpha: 0.72),
        );
      } else {
        // Subtle idle tick mark matching editorial timeline aesthetic
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, baselineY - 2, barW, 2),
            const Radius.circular(1),
          ),
          Paint()
            ..color = h == currentHour
                ? accent.withValues(alpha: 0.55)
                : trackColor.withValues(alpha: 0.75),
        );
      }
    }

    const marks = {0: '12a', 6: '6a', 12: '12p', 18: '6p', 23: '11p'};
    marks.forEach((hour, text) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: hour == currentHour ? FontWeight.w700 : FontWeight.w500,
            color: hour == currentHour ? accent : labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (hour * slot + slot / 2 - tp.width / 2)
          .clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(x, baselineY + 5));
    });
  }

  @override
  bool shouldRepaint(covariant _HourlyChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.accent != accent ||
        oldDelegate.currentHour != currentHour;
  }
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({
    required this.minutes,
    required this.labels,
    required this.theme,
  });

  final List<int> minutes;
  final List<String> labels;
  final StandByTheme theme;

  @override
  Widget build(BuildContext context) {
    final maxVal = minutes.fold<int>(25, math.max);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(minutes.length, (i) {
        final m = minutes[i];
        final frac = (m / maxVal).clamp(0.0, 1.0);
        final isToday = i == minutes.length - 1;
        return Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                m > 0 ? '${m}m' : '',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: isToday ? theme.accent : theme.secondaryText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 22,
                height: m > 0 ? (frac * 56).clamp(6.0, 56.0) : 3,
                decoration: BoxDecoration(
                  color: m > 0
                      ? (isToday
                          ? theme.accent
                          : theme.accent.withValues(alpha: 0.65))
                      : theme.surfaceBorder.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                i < labels.length ? labels[i] : '',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? theme.accent : theme.secondaryText,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _HeatmapGrid extends StatelessWidget {
  const _HeatmapGrid({
    required this.heatmapMinutes,
    required this.theme,
  });

  final Map<String, int> heatmapMinutes;
  final StandByTheme theme;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const totalDays = 70; // 10 weeks x 7 days
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: List.generate(totalDays, (i) {
        final date = now.subtract(Duration(days: totalDays - 1 - i));
        final key =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final mins = heatmapMinutes[key] ?? 0;
        final alpha = mins == 0
            ? 0.08
            : mins < 25
                ? 0.30
                : mins < 60
                    ? 0.56
                    : mins < 120
                        ? 0.78
                        : 1.0;
        return Tooltip(
          message: '${date.month}/${date.day}: ${mins}m',
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: mins == 0
                  ? theme.secondaryText.withValues(alpha: alpha)
                  : theme.accent.withValues(alpha: alpha),
              borderRadius: BorderRadius.circular(3.5),
            ),
          ),
        );
      }),
    );
  }
}
