import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../widgets/agenda_widget.dart';
import '../widgets/alarms_widget.dart';
import '../widgets/ambient_prism_mesh.dart';
import '../widgets/calendar_widget.dart';
import '../widgets/clock_faces_widget.dart';
import '../widgets/glass_tap_scale.dart';
import '../widgets/media_player_widget.dart';
import '../widgets/pomodoro_widget.dart';
import 'alarm_ring_screen.dart';
import 'home_settings_screen.dart';

class StandByScreen extends StatefulWidget {
  const StandByScreen({super.key, required this.controller});

  final DockController controller;

  @override
  State<StandByScreen> createState() => _StandByScreenState();
}

class _StandByScreenState extends State<StandByScreen>
    with WidgetsBindingObserver {
  late final PageController _clockPageCtrl;
  late final PageController _slidePageCtrl;
  Timer? _autoCycleTimer;
  Timer? _barHideTimer;
  int _lastIntervalSec = -1;
  bool _barsVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clockPageCtrl = PageController(
      initialPage: widget.controller.clockFaceIndex,
    );
    _slidePageCtrl = PageController(
      initialPage: widget.controller.activeSlideIndex,
    );
    widget.controller.addListener(_syncAutoCycle);
    _syncAutoCycle();
    _scheduleHideBars();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_syncAutoCycle);
    _autoCycleTimer?.cancel();
    _barHideTimer?.cancel();
    _clockPageCtrl.dispose();
    _slidePageCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.refreshSystemState();
    }
  }

  void _revealBars() {
    _barHideTimer?.cancel();
    if (!_barsVisible && mounted) {
      setState(() => _barsVisible = true);
    }
    _scheduleHideBars();
  }

  void _scheduleHideBars() {
    _barHideTimer?.cancel();
    _barHideTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted && _barsVisible) {
        setState(() => _barsVisible = false);
      }
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification ||
        notification is ScrollUpdateNotification) {
      _revealBars();
    } else if (notification is ScrollEndNotification) {
      _scheduleHideBars();
    }
    return false;
  }

  void _syncAutoCycle() {
    final sec = widget.controller.slideshowIntervalSeconds;
    if (sec == _lastIntervalSec) return;
    _lastIntervalSec = sec;
    _autoCycleTimer?.cancel();
    if (sec <= 0) return;

    _autoCycleTimer = Timer.periodic(Duration(seconds: sec), (_) {
      if (!mounted || !_slidePageCtrl.hasClients) return;
      final ctrl = widget.controller;
      if (ctrl.pomodoroRunning &&
          ctrl.pomodoroSettings.pinSlideWhileRunning &&
          ctrl.activeSlideIndex == WidgetSlide.pomodoro.index) {
        return;
      }
      final next = (ctrl.activeSlideIndex + 1) % WidgetSlide.values.length;
      _slidePageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
      );
    });
  }

  void _jumpToSlide(int index) {
    _revealBars();
    widget.controller.hapticTap();
    widget.controller.setActiveSlideIndex(index);
    if (_slidePageCtrl.hasClients) {
      _slidePageCtrl.animateToPage(
        index,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.isAlarmRinging) {
          return AlarmRingScreen(controller: controller);
        }

        final theme = controller.theme;
        final minute = controller.now.minute;
        final dx = controller.pixelShiftEnabled
            ? ((minute % 5) - 2) * 1.4
            : 0.0;
        final dy = controller.pixelShiftEnabled
            ? (((minute ~/ 2) % 3) - 1) * 1.4
            : 0.0;

        final overrideGlow =
            controller.pomodoroRunning &&
                controller.activeSlideIndex == WidgetSlide.pomodoro.index
            ? pomodoroPhaseColor(theme, controller.pomodoroPhase)
            : null;

        return Scaffold(
          backgroundColor: theme.background,
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _revealBars,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AmbientPrismMesh(theme: theme, overrideAccent: overrideGlow),
                SafeArea(
                  child: Transform.translate(
                    offset: Offset(dx, dy),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                      child: Column(
                        children: [
                          // Minimal, quiet top rail (dims softly when idle)
                          AnimatedOpacity(
                            opacity: _barsVisible ? 1.0 : 0.48,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                            child: SizedBox(
                              height: 28,
                              child: Row(
                                children: [
                                  GlassTapScale(
                                    onTap: () {
                                      _revealBars();
                                      controller.nextTheme();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: theme.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            theme.name,
                                            style: TextStyle(
                                              fontSize: 11,
                                              letterSpacing: 0.4,
                                              fontWeight: FontWeight.w500,
                                              color: theme.secondaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (controller.pomodoroRunning &&
                                      controller.activeSlideIndex !=
                                          WidgetSlide.pomodoro.index) ...[
                                    const SizedBox(width: 8),
                                    GlassTapScale(
                                      onTap: () => _jumpToSlide(
                                        WidgetSlide.pomodoro.index,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: pomodoroPhaseColor(
                                            theme,
                                            controller.pomodoroPhase,
                                          ).withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          controller.pomodoroFormattedTime,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: theme.primaryText,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  Icon(
                                    controller.battery.isCharging
                                        ? Icons.battery_charging_full_rounded
                                        : Icons.battery_std_rounded,
                                    size: 15,
                                    color: controller.battery.isCharging
                                        ? theme.breakAccent
                                        : theme.secondaryText.withValues(
                                            alpha: 0.8,
                                          ),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${controller.battery.level}%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.secondaryText,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  GlassTapScale(
                                    onTap: () {
                                      _revealBars();
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => HomeSettingsScreen(
                                            controller: controller,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.tune_rounded,
                                        size: 18,
                                        color: theme.primaryText.withValues(
                                          alpha: 0.85,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Main full-bleed dual-bay StandBy dock with auto-hiding floating indicators
                          Expanded(
                            child: Stack(
                              children: [
                                Row(
                                  children: [
                                    // Left Bay: 6 Swipable Clocks
                                    Expanded(
                                      flex: 5,
                                      child: NotificationListener<ScrollNotification>(
                                        onNotification: _onScrollNotification,
                                        child: PageView.builder(
                                          controller: _clockPageCtrl,
                                          physics: const BouncingScrollPhysics(
                                            parent:
                                                AlwaysScrollableScrollPhysics(),
                                          ),
                                          itemCount: ClockFace.values.length,
                                          onPageChanged: (idx) {
                                            _revealBars();
                                            controller.hapticTap();
                                            controller.setClockFaceIndex(idx);
                                          },
                                          itemBuilder: (context, index) {
                                            return RepaintBoundary(
                                              child: _ElasticPageItem(
                                                controller: _clockPageCtrl,
                                                index: index,
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 4,
                                                      ),
                                                  child: ClockFacesWidget(
                                                    face:
                                                        ClockFace.values[index],
                                                    now: controller.now,
                                                    theme: theme,
                                                    use24Hour:
                                                        controller.use24Hour,
                                                    batteryLevel: controller
                                                        .battery
                                                        .level,
                                                    isCharging: controller
                                                        .battery
                                                        .isCharging,
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    // Right Bay: Spacious Swipable Slideshow
                                    Expanded(
                                      flex: 6,
                                      child: NotificationListener<ScrollNotification>(
                                        onNotification: _onScrollNotification,
                                        child: PageView.builder(
                                          controller: _slidePageCtrl,
                                          physics: const BouncingScrollPhysics(
                                            parent:
                                                AlwaysScrollableScrollPhysics(),
                                          ),
                                          scrollDirection: Axis.horizontal,
                                          itemCount: WidgetSlide.values.length,
                                          onPageChanged: (idx) {
                                            _revealBars();
                                            controller.hapticTap();
                                            controller.setActiveSlideIndex(idx);
                                          },
                                          itemBuilder: (context, index) {
                                            final Widget slideWidget;
                                            switch (WidgetSlide.values[index]) {
                                              case WidgetSlide.pomodoro:
                                                slideWidget = PomodoroWidget(
                                                  controller: controller,
                                                  overlayBarVisible:
                                                      _barsVisible,
                                                );
                                              case WidgetSlide.agenda:
                                                slideWidget = AgendaWidget(
                                                  controller: controller,
                                                );
                                              case WidgetSlide.calendar:
                                                slideWidget = CalendarWidget(
                                                  controller: controller,
                                                  overlayBarVisible:
                                                      _barsVisible,
                                                );
                                              case WidgetSlide.media:
                                                slideWidget = MediaPlayerWidget(
                                                  controller: controller,
                                                );
                                              case WidgetSlide.alarms:
                                                slideWidget = AlarmsWidget(
                                                  controller: controller,
                                                  overlayBarVisible:
                                                      _barsVisible,
                                                );
                                            }
                                            return RepaintBoundary(
                                              child: _ElasticPageItem(
                                                controller: _slidePageCtrl,
                                                index: index,
                                                child: slideWidget,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                // Auto-hiding bottom indicator overlay (disappears when idle, reappears on scroll!)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 6,
                                  child: IgnorePointer(
                                    ignoring: !_barsVisible,
                                    child: AnimatedSlide(
                                      offset: _barsVisible
                                          ? Offset.zero
                                          : const Offset(0, 0.7),
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      child: AnimatedOpacity(
                                        opacity: _barsVisible ? 1.0 : 0.0,
                                        duration: const Duration(
                                          milliseconds: 280,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 5,
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: List.generate(
                                                  ClockFace.values.length,
                                                  (idx) {
                                                    final selected =
                                                        idx ==
                                                        controller
                                                            .clockFaceIndex;
                                                    return AnimatedContainer(
                                                      duration: const Duration(
                                                        milliseconds: 220,
                                                      ),
                                                      curve: Curves.easeOutBack,
                                                      margin:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 3,
                                                          ),
                                                      width: selected ? 18 : 5,
                                                      height: 4.5,
                                                      decoration: BoxDecoration(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              3,
                                                            ),
                                                        color: selected
                                                            ? theme.accent
                                                            : theme
                                                                  .secondaryText
                                                                  .withValues(
                                                                    alpha: 0.35,
                                                                  ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              flex: 6,
                                              child: Center(
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: theme.background
                                                        .withValues(
                                                          alpha: 0.96,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          16,
                                                        ),
                                                    border: Border.all(
                                                      color: theme.surfaceBorder
                                                          .withValues(
                                                            alpha: 0.78,
                                                          ),
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withValues(
                                                              alpha: 0.55,
                                                            ),
                                                        blurRadius: 18,
                                                        offset: const Offset(
                                                          0,
                                                          6,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: List.generate(
                                                      WidgetSlide.values.length,
                                                      (idx) {
                                                        final slide =
                                                            WidgetSlide
                                                                .values[idx];
                                                        final selected =
                                                            idx ==
                                                            controller
                                                                .activeSlideIndex;
                                                        return GlassTapScale(
                                                          onTap: () =>
                                                              _jumpToSlide(idx),
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal: 7,
                                                                  vertical: 2,
                                                                ),
                                                            child: AnimatedDefaultTextStyle(
                                                              duration:
                                                                  const Duration(
                                                                    milliseconds:
                                                                        200,
                                                                  ),
                                                              style: TextStyle(
                                                                fontSize: 10.5,
                                                                letterSpacing:
                                                                    0.5,
                                                                fontWeight:
                                                                    selected
                                                                    ? FontWeight
                                                                          .w700
                                                                    : FontWeight
                                                                          .w500,
                                                                color: selected
                                                                    ? theme
                                                                          .accent
                                                                    : theme
                                                                          .secondaryText
                                                                          .withValues(
                                                                            alpha:
                                                                                0.65,
                                                                          ),
                                                              ),
                                                              child: Text(
                                                                slide
                                                                    .shortLabel,
                                                              ),
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ElasticPageItem extends StatelessWidget {
  const _ElasticPageItem({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        double delta = 0;
        if (controller.position.haveDimensions) {
          delta =
              (controller.page ?? controller.initialPage.toDouble()) - index;
        }
        final dist = delta.abs().clamp(0.0, 1.0);
        final scale = 1.0 - (dist * 0.05);
        final opacity = (1.0 - (dist * 0.25)).clamp(0.7, 1.0);
        return Transform.scale(
          scale: scale,
          child: Opacity(opacity: opacity, child: child),
        );
      },
      child: child,
    );
  }
}
