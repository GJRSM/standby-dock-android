import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:standby_dock/core/dock_controller.dart';
import 'package:standby_dock/core/theme_presets.dart';
import 'package:standby_dock/models/calendar_entry.dart';
import 'package:standby_dock/models/pomodoro_state.dart';
import 'package:standby_dock/screens/home_settings_screen.dart';
import 'package:standby_dock/screens/pomodoro_stats_screen.dart';
import 'package:standby_dock/screens/standby_screen.dart';
import 'package:standby_dock/widgets/analog_clock_widget.dart';
import 'package:standby_dock/widgets/tourbillon_clock_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Pomodoro, Theme, Calendar & Vibration logic', () {
    test('defaults to Claude Warm theme and supports Full Black + 6 clocks', () {
      final ctrl = DockController();
      expect(ctrl.theme.id, StandByThemeId.claudeWarm);

      final fullBlackIdx = StandByTheme.presets
          .indexWhere((t) => t.id == StandByThemeId.fullBlack);
      expect(fullBlackIdx, greaterThanOrEqualTo(0));
      ctrl.setThemeIndex(fullBlackIdx);
      expect(ctrl.theme.background, const Color(0xFF000000));

      expect(ClockFace.values.contains(ClockFace.analogClassic), isTrue);
      expect(ClockFace.values.contains(ClockFace.mechanicalTourbillon), isTrue);

      ctrl.setAlarmVibrateEnabled(false);
      expect(ctrl.alarmVibrateEnabled, isFalse);
      ctrl.setAlarmVibrationPattern(AlarmVibrationPattern.heartbeat);
      expect(ctrl.alarmVibrationPattern, AlarmVibrationPattern.heartbeat);
      ctrl.setVibrationIntensity(255);
      expect(ctrl.vibrationIntensity, 255);
      ctrl.dispose();
    });

    test('alternates Focus -> Short Break -> Focus -> Long Break -> reset', () {
      final ctrl = DockController();
      ctrl.updatePomodoroSettings(
        const PomodoroSettings(
          focusMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
          sessionsBeforeLongBreak: 3,
          autoAlternate: true,
        ),
      );
      expect(ctrl.pomodoroPhase, PomodoroPhase.focus);
      ctrl.skipPomodoroPhase();
      expect(ctrl.pomodoroPhase, PomodoroPhase.shortBreak);
      ctrl.skipPomodoroPhase();
      expect(ctrl.pomodoroSessionIndex, 2);
      ctrl.skipPomodoroPhase();
      ctrl.skipPomodoroPhase();
      expect(ctrl.pomodoroSessionIndex, 3);
      ctrl.skipPomodoroPhase();
      expect(ctrl.pomodoroPhase, PomodoroPhase.longBreak);
      ctrl.skipPomodoroPhase();
      expect(ctrl.pomodoroPhase, PomodoroPhase.focus);
      expect(ctrl.pomodoroSessionIndex, 1);
      ctrl.dispose();
    });

    test('adds and removes calendar occasions with reminders', () async {
      final ctrl = DockController();
      final now = DateTime.now();
      final entry = CalendarEntry(
        id: 'occ_1',
        notificationId: 6001,
        title: 'Mom Birthday Dinner',
        type: CalendarEntryType.occasion,
        year: now.year,
        month: now.month,
        day: now.day,
        hour: 20,
        minute: 30,
        reminderMinutesBefore: 60,
      );
      await ctrl.addCalendarEntry(entry);
      expect(ctrl.eventsForDate(now).length, 1);
      expect(ctrl.agendaItems.any((e) => e.title == 'Mom Birthday Dinner'), isTrue);

      await ctrl.removeCalendarEntry('occ_1');
      expect(ctrl.eventsForDate(now), isEmpty);
      ctrl.dispose();
    });
  });

  group('StandByScreen v1.3 UI verification', () {
    testWidgets('Pomodoro, Tasks shred delete, Calendar, and Media deck render cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(915, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = DockController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: StandByScreen(controller: ctrl),
        ),
      );
      await tester.pump();
      expect(find.text('POMODORO FOCUS'), findsOneWidget);

      // While the floating nav bar is initially visible, the Pomodoro footer fades out
      AnimatedOpacity footerOpacity() {
        return tester.widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text('Edit'),
            matching: find.byType(AnimatedOpacity),
          ).first,
        );
      }

      expect(footerOpacity().opacity, 0.0);

      // After idle timeout, floating bar hides and Pomodoro footer fades cleanly back in
      await tester.pump(const Duration(milliseconds: 2400));
      await tester.pump(const Duration(milliseconds: 350));
      expect(footerOpacity().opacity, 1.0);

      // Bring bar back by tapping or scrolling the slideshow
      await tester.drag(find.text('POMODORO FOCUS'), const Offset(-30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(footerOpacity().opacity, 0.0);

      await tester.tap(find.text('Tasks'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text("TODAY'S AGENDA"), findsOneWidget);

      final initialCount = ctrl.tasks.length;
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 580));
      await tester.pump();
      expect(ctrl.tasks.length, initialCount - 1);

      await tester.tap(find.text('Cal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('Event'), findsOneWidget);

      await tester.tap(find.text('Media'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('NOW PLAYING'), findsOneWidget);
      expect(find.text('Grant Media Access'), findsOneWidget);

      // Cycle timeline style chip from Apple Bar -> Waveform
      await tester.tap(find.text('Apple Bar'));
      await tester.pump();
      expect(find.text('Waveform'), findsOneWidget);

      // Auto-hide lower tab bar after idle timeout
      await tester.pump(const Duration(milliseconds: 2400));
      await tester.pump(const Duration(milliseconds: 350));
      final animatedOpacities = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .toList();
      expect(animatedOpacities.any((w) => w.opacity == 0.0), isTrue);
    });

    testWidgets('renders Analog Watch, Tourbillon Mech, and Settings footer',
        (tester) async {
      final ctrl = DockController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Column(
            children: [
              Expanded(
                child: AnalogClockWidget(now: DateTime(2026, 12, 22, 10, 10, 30), theme: ctrl.theme),
              ),
              Expanded(
                child: TourbillonClockWidget(
                  now: DateTime(2026, 12, 22, 10, 10, 30),
                  theme: ctrl.theme,
                  batteryLevel: 84,
                  isCharging: true,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AnalogClockWidget), findsOneWidget);
      expect(find.byType(TourbillonClockWidget), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: HomeSettingsScreen(controller: ctrl),
        ),
      );
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('VIBRATION MOTOR & HAPTICS'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('VIBRATION MOTOR & HAPTICS'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('DEVELOPER INSIGHT'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('DEVELOPER INSIGHT'), findsOneWidget);
      expect(find.text('Star on GitHub'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('made with love my GJRSM'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('made with love my GJRSM'), findsOneWidget);
    });

    testWidgets('renders PomodoroStatsScreen with TODAY, THIS WEEK, and ALL TIME stats',
        (tester) async {
      tester.view.physicalSize = const Size(915, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = DockController();
      addTearDown(ctrl.dispose);

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      ctrl.recordPomodoroLog(
        PomodoroSessionLog(
          id: 's1',
          completedAtEpochMs: nowMs,
          durationMinutes: 25,
          phase: PomodoroPhase.focus,
          completed: true,
          taskTitle: 'Design Review',
        ),
      );
      ctrl.recordPomodoroLog(
        PomodoroSessionLog(
          id: 's2',
          completedAtEpochMs: nowMs - 1000 * 60 * 60,
          durationMinutes: 10,
          phase: PomodoroPhase.focus,
          completed: false,
          taskTitle: 'Interrupted Block',
        ),
      );

      final today = ctrl.pomodoroStats(PomodoroStatsRange.today);
      expect(today.rounds, 1);
      expect(today.focusMinutes, 25);
      expect(today.completionPercent, 50);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: PomodoroStatsScreen(controller: ctrl),
        ),
      );
      await tester.pump();

      expect(find.text('STATISTICS'), findsOneWidget);
      expect(find.text('ROUNDS'), findsOneWidget);
      expect(find.text('FOCUS TIME'), findsOneWidget);
      expect(find.text('COMPLETION'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('SESSIONS BY HOUR'), findsOneWidget);

      await tester.tap(find.text('THIS WEEK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.text('LAST 7 DAYS'), findsOneWidget);

      await tester.tap(find.text('ALL TIME'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.text('CONSISTENCY HEATMAP'), findsOneWidget);
    });
  });
}
