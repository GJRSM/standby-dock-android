import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../core/theme_presets.dart';
import '../models/pomodoro_state.dart';
import '../screens/pomodoro_stats_screen.dart';
import 'glass_tap_scale.dart';
import 'liquid_glass_container.dart';

Color pomodoroPhaseColor(StandByTheme theme, PomodoroPhase phase) {
  switch (phase) {
    case PomodoroPhase.focus:
      return theme.accent;
    case PomodoroPhase.shortBreak:
      return theme.breakAccent;
    case PomodoroPhase.longBreak:
      return theme.longBreakAccent;
  }
}

class PomodoroWidget extends StatelessWidget {
  const PomodoroWidget({
    super.key,
    required this.controller,
    this.overlayBarVisible = false,
  });

  final DockController controller;
  final bool overlayBarVisible;

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    final phase = controller.pomodoroPhase;
    final phaseColor = pomodoroPhaseColor(theme, phase);
    final settings = controller.pomodoroSettings;
    final running = controller.pomodoroRunning;
    final activeTask = controller.activeFocusTask;
    final notice = controller.lastPomodoroNotice;

    return LiquidGlassContainer(
      theme: theme,
      accentGlow: running ? phaseColor : null,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.timelapse_rounded, size: 15, color: phaseColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'POMODORO FOCUS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: phaseColor,
                  ),
                ),
              ),
              GlassTapScale(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PomodoroStatsScreen(controller: controller),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: phaseColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: phaseColor.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    '${controller.pomodoroCompletedToday} • ${controller.pomodoroFocusedMinutesToday}m',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: theme.primaryText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GlassTapScale(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PomodoroStatsScreen(controller: controller),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.surfaceBorder),
                  ),
                  child: Icon(
                    Icons.bar_chart_rounded,
                    size: 16,
                    color: phaseColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GlassTapScale(
                onTap: () => showPomodoroSettingsSheet(context, controller),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.surfaceBorder),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 16,
                    color: theme.primaryText,
                  ),
                ),
              ),
            ],
          ),
          if (notice != null) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: controller.clearPomodoroNotice,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: phaseColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: phaseColor.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_rounded,
                      size: 13,
                      color: phaseColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        notice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryText,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: theme.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          // Main body: Ring gauge on left + Controls & task on right
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 330;
                final ringSize = math
                    .min(constraints.maxHeight - 4, compact ? 128.0 : 156.0)
                    .clamp(96.0, 170.0);

                final ringWidget = SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size(ringSize, ringSize),
                        painter: _PomodoroRingPainter(
                          progress: controller.pomodoroProgress,
                          trackColor: theme.surfaceBorder.withValues(
                            alpha: 0.30,
                          ),
                          progressColor: phaseColor,
                          running: running,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                phase.label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.8,
                                  color: phaseColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                controller.pomodoroFormattedTime,
                                style: TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                  color: theme.primaryText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              _SessionDots(
                                total: settings.sessionsBeforeLongBreak,
                                current: controller.pomodoroSessionIndex,
                                color: phaseColor,
                                inactiveColor: theme.secondaryText,
                                isBreak: phase != PomodoroPhase.focus,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );

                final controlsWidget = Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Phase switcher pills
                    Row(
                      children: PomodoroPhase.values.map((p) {
                        final selected = p == phase;
                        final c = pomodoroPhaseColor(theme, p);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: GlassTapScale(
                              onTap: () => controller.selectPomodoroPhase(p),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? c.withValues(alpha: 0.24)
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? c.withValues(alpha: 0.65)
                                        : theme.surfaceBorder.withValues(
                                            alpha: 0.35,
                                          ),
                                  ),
                                ),
                                child: Text(
                                  p.shortLabel,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? theme.primaryText
                                        : theme.secondaryText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    // Linked task preview
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.surfaceBorder.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            activeTask != null
                                ? Icons.radio_button_unchecked_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 14,
                            color: phaseColor,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              activeTask != null
                                  ? activeTask.title
                                  : 'Round ${controller.pomodoroSessionIndex} of ${settings.sessionsBeforeLongBreak}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: theme.primaryText.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Primary controls
                    Row(
                      children: [
                        GlassTapScale(
                          onTap: () => controller.resetPomodoro(),
                          onLongPress: () =>
                              controller.resetPomodoro(resetCycle: true),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.surfaceBorder),
                            ),
                            child: Icon(
                              Icons.replay_rounded,
                              size: 18,
                              color: theme.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassTapScale(
                            onTap: controller.togglePomodoroRun,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              height: 40,
                              decoration: BoxDecoration(
                                color: running
                                    ? phaseColor.withValues(alpha: 0.22)
                                    : phaseColor,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: phaseColor,
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    running
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 20,
                                    color: running
                                        ? theme.primaryText
                                        : theme.background,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    running ? 'Pause' : 'Start',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: running
                                          ? theme.primaryText
                                          : theme.background,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassTapScale(
                          onTap: controller.skipPomodoroPhase,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.surfaceBorder),
                            ),
                            child: Icon(
                              Icons.skip_next_rounded,
                              size: 20,
                              color: theme.primaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );

                return Row(
                  children: [
                    Center(child: ringWidget),
                    const SizedBox(width: 14),
                    Expanded(child: controlsWidget),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          // Footer session alternation indicator (fades smoothly while floating bar is shown)
          IgnorePointer(
            ignoring: overlayBarVisible,
            child: AnimatedOpacity(
              opacity: overlayBarVisible ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: GestureDetector(
                onTap: () => showPomodoroSettingsSheet(context, controller),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 13,
                      color: theme.secondaryText,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${settings.focusMinutes}m / ${settings.shortBreakMinutes}m / ${settings.longBreakMinutes}m • ${settings.sessionsBeforeLongBreak}x • ${settings.autoAlternate ? 'Auto-alternate' : 'Manual'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: theme.secondaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: phaseColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionDots extends StatelessWidget {
  const _SessionDots({
    required this.total,
    required this.current,
    required this.color,
    required this.inactiveColor,
    required this.isBreak,
  });

  final int total;
  final int current;
  final Color color;
  final Color inactiveColor;
  final bool isBreak;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final roundNum = i + 1;
        final filled = isBreak ? roundNum <= current : roundNum < current;
        final active = !isBreak && roundNum == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          width: active ? 14 : 7,
          height: 7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: filled || active
                ? color
                : inactiveColor.withValues(alpha: 0.30),
          ),
        );
      }),
    );
  }
}

class _PomodoroRingPainter extends CustomPainter {
  _PomodoroRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.running,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final bool running;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 9;
    const strokeWidth = 9.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = math.pi * 2 * (1.0 - progress).clamp(0.0, 1.0);
    if (running) {
      final glowPaint = Paint()
        ..color = progressColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        glowPaint,
      );
    }

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PomodoroRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.running != running ||
        oldDelegate.trackColor != trackColor;
  }
}

Future<void> showPomodoroSettingsSheet(
  BuildContext context,
  DockController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PomodoroSettingsSheet(controller: controller),
  );
}

class _PomodoroSettingsSheet extends StatefulWidget {
  const _PomodoroSettingsSheet({required this.controller});

  final DockController controller;

  @override
  State<_PomodoroSettingsSheet> createState() => _PomodoroSettingsSheetState();
}

class _PomodoroSettingsSheetState extends State<_PomodoroSettingsSheet> {
  late PomodoroSettings _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.controller.pomodoroSettings;
  }

  void _apply() {
    widget.controller.updatePomodoroSettings(_draft);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.controller.theme;
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF101319),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.surfaceBorder),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.timelapse_rounded, color: theme.accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pomodoro Session Settings',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: theme.primaryText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: theme.secondaryText),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'QUICK ALTERNATION PRESETS',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PomodoroPreset.defaults.map((preset) {
                  final isMatch =
                      _draft.focusMinutes == preset.focusMinutes &&
                      _draft.shortBreakMinutes == preset.shortBreakMinutes &&
                      _draft.longBreakMinutes == preset.longBreakMinutes &&
                      _draft.sessionsBeforeLongBreak ==
                          preset.sessionsBeforeLongBreak;
                  return GlassTapScale(
                    onTap: () {
                      setState(() {
                        _draft = _draft.copyWith(
                          focusMinutes: preset.focusMinutes,
                          shortBreakMinutes: preset.shortBreakMinutes,
                          longBreakMinutes: preset.longBreakMinutes,
                          sessionsBeforeLongBreak:
                              preset.sessionsBeforeLongBreak,
                        );
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isMatch
                            ? theme.accent.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isMatch ? theme.accent : theme.surfaceBorder,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            preset.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.primaryText,
                            ),
                          ),
                          Text(
                            preset.summary,
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              _StepperRow(
                label: 'Focus Duration',
                valueLabel: '${_draft.focusMinutes} min',
                accent: theme.accent,
                theme: theme,
                onDecrement: () => setState(() {
                  _draft = _draft.copyWith(
                    focusMinutes: _draft.focusMinutes > 5
                        ? _draft.focusMinutes - 5
                        : _draft.focusMinutes - 1,
                  );
                }),
                onIncrement: () => setState(() {
                  _draft = _draft.copyWith(
                    focusMinutes: _draft.focusMinutes < 5
                        ? _draft.focusMinutes + 1
                        : _draft.focusMinutes + 5,
                  );
                }),
              ),
              _StepperRow(
                label: 'Short Break',
                valueLabel: '${_draft.shortBreakMinutes} min',
                accent: theme.breakAccent,
                theme: theme,
                onDecrement: () => setState(() {
                  _draft = _draft.copyWith(
                    shortBreakMinutes: _draft.shortBreakMinutes - 1,
                  );
                }),
                onIncrement: () => setState(() {
                  _draft = _draft.copyWith(
                    shortBreakMinutes: _draft.shortBreakMinutes + 1,
                  );
                }),
              ),
              _StepperRow(
                label: 'Long Break',
                valueLabel: '${_draft.longBreakMinutes} min',
                accent: theme.longBreakAccent,
                theme: theme,
                onDecrement: () => setState(() {
                  _draft = _draft.copyWith(
                    longBreakMinutes: _draft.longBreakMinutes - 5,
                  );
                }),
                onIncrement: () => setState(() {
                  _draft = _draft.copyWith(
                    longBreakMinutes: _draft.longBreakMinutes + 5,
                  );
                }),
              ),
              _StepperRow(
                label: 'Focus Rounds Before Long Break',
                valueLabel: '${_draft.sessionsBeforeLongBreak} sessions',
                accent: theme.accentSecondary,
                theme: theme,
                onDecrement: () => setState(() {
                  _draft = _draft.copyWith(
                    sessionsBeforeLongBreak: _draft.sessionsBeforeLongBreak - 1,
                  );
                }),
                onIncrement: () => setState(() {
                  _draft = _draft.copyWith(
                    sessionsBeforeLongBreak: _draft.sessionsBeforeLongBreak + 1,
                  );
                }),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: theme.accent,
                title: Text(
                  'Auto-alternate sessions',
                  style: TextStyle(color: theme.primaryText, fontSize: 13.5),
                ),
                subtitle: Text(
                  'Automatically start the next break or focus block',
                  style: TextStyle(color: theme.secondaryText, fontSize: 11),
                ),
                value: _draft.autoAlternate,
                onChanged: (v) =>
                    setState(() => _draft = _draft.copyWith(autoAlternate: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: theme.accent,
                title: Text(
                  'Chime & vibrate on switch',
                  style: TextStyle(color: theme.primaryText, fontSize: 13.5),
                ),
                value: _draft.soundAndVibrate,
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(soundAndVibrate: v),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: theme.accent,
                title: Text(
                  'Stay on Pomodoro while running',
                  style: TextStyle(color: theme.primaryText, fontSize: 13.5),
                ),
                subtitle: Text(
                  'Pauses automatic slideshow cycling during active sessions',
                  style: TextStyle(color: theme.secondaryText, fontSize: 11),
                ),
                value: _draft.pinSlideWhileRunning,
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(pinSlideWhileRunning: v),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accent,
                  foregroundColor: theme.background,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _apply,
                child: const Text(
                  'Save Session Settings',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueLabel,
    required this.accent,
    required this.theme,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueLabel;
  final Color accent;
  final StandByTheme theme;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: theme.primaryText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          _CircleStepButton(
            icon: Icons.remove_rounded,
            theme: theme,
            onTap: onDecrement,
          ),
          SizedBox(
            width: 82,
            child: Text(
              valueLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          _CircleStepButton(
            icon: Icons.add_rounded,
            theme: theme,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _CircleStepButton extends StatelessWidget {
  const _CircleStepButton({
    required this.icon,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final StandByTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassTapScale(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
          border: Border.all(color: theme.surfaceBorder),
        ),
        child: Icon(icon, size: 17, color: theme.primaryText),
      ),
    );
  }
}
