import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../core/theme_presets.dart';
import '../widgets/ambient_prism_mesh.dart';
import '../widgets/glass_tap_scale.dart';
import '../widgets/liquid_glass_container.dart';
import '../widgets/pomodoro_widget.dart';

class HomeSettingsScreen extends StatelessWidget {
  const HomeSettingsScreen({
    super.key,
    required this.controller,
  });

  final DockController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final theme = controller.theme;
        final perms = controller.permissions;
        final pomo = controller.pomodoroSettings;

        return Scaffold(
          backgroundColor: theme.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              AmbientPrismMesh(theme: theme),
              SafeArea(
                child: Column(
                  children: [
                    // Top header bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/icon/app_icon.png',
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'StandBy Dock Settings',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: theme.primaryText,
                                  ),
                                ),
                                Text(
                                  'v1.6.1 • Clean Floating Nav & Media Sync',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: theme.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GlassTapScale(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: theme.accent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.desktop_windows_rounded,
                                    size: 16,
                                    color: theme.background,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Enter StandBy Dock',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: theme.background,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                        children: [
                          // Themes
                          LiquidGlassContainer(
                            theme: theme,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'THEME PRESETS',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                    color: theme.accent,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: List.generate(
                                    StandByTheme.presets.length,
                                    (idx) {
                                      final p = StandByTheme.presets[idx];
                                      final active = idx == controller.themeIndex;
                                      return GlassTapScale(
                                        onTap: () => controller.setThemeIndex(idx),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: active
                                                ? p.accent.withValues(alpha: 0.22)
                                                : Colors.white
                                                    .withValues(alpha: 0.05),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: active
                                                  ? p.accent
                                                  : theme.surfaceBorder,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 12,
                                                height: 12,
                                                decoration: BoxDecoration(
                                                  color: p.accent,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 7),
                                              Text(
                                                p.name,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: active
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  color: theme.primaryText,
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
                          const SizedBox(height: 12),
                          // Pomodoro & Slideshow settings
                          LiquidGlassContainer(
                            theme: theme,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'POMODORO & SLIDESHOW',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.6,
                                        color: theme.accent,
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: () =>
                                          showPomodoroSettingsSheet(
                                        context,
                                        controller,
                                      ),
                                      icon: Icon(
                                        Icons.tune_rounded,
                                        size: 16,
                                        color: theme.accent,
                                      ),
                                      label: Text(
                                        'Configure Sessions',
                                        style: TextStyle(
                                          color: theme.accent,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  'Current cycle: ${pomo.focusMinutes}m focus → ${pomo.shortBreakMinutes}m short break (${pomo.sessionsBeforeLongBreak}x) → ${pomo.longBreakMinutes}m long break • ${pomo.autoAlternate ? 'Auto-alternate ON' : 'Manual switch'}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Slideshow Auto-Cycle Interval',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [0, 10, 20, 30, 60].map((sec) {
                                    final selected =
                                        controller.slideshowIntervalSeconds ==
                                            sec;
                                    final label = sec == 0 ? 'Manual' : '${sec}s';
                                    return GlassTapScale(
                                      onTap: () => controller
                                          .setSlideshowIntervalSeconds(sec),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? theme.accent
                                                  .withValues(alpha: 0.22)
                                              : Colors.white
                                                  .withValues(alpha: 0.05),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: selected
                                                ? theme.accent
                                                : theme.surfaceBorder,
                                          ),
                                        ),
                                        child: Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: theme.primaryText,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Now Playing Timeline Style',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: TimelineStyle.values.map((style) {
                                    final selected =
                                        controller.timelineStyle == style;
                                    return GlassTapScale(
                                      onTap: () =>
                                          controller.setTimelineStyle(style),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? theme.accent
                                                  .withValues(alpha: 0.22)
                                              : Colors.white
                                                  .withValues(alpha: 0.05),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: selected
                                                ? theme.accent
                                                : theme.surfaceBorder,
                                          ),
                                        ),
                                        child: Text(
                                          style.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: theme.primaryText,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Display & clock options
                          LiquidGlassContainer(
                            theme: theme,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CLOCK & DISPLAY',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                    color: theme.accent,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: List.generate(
                                    ClockFace.values.length,
                                    (idx) {
                                      final face = ClockFace.values[idx];
                                      final active =
                                          idx == controller.clockFaceIndex;
                                      return GlassTapScale(
                                        onTap: () =>
                                            controller.setClockFaceIndex(idx),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: active
                                                ? theme.accent
                                                    .withValues(alpha: 0.22)
                                                : Colors.white
                                                    .withValues(alpha: 0.05),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: active
                                                  ? theme.accent
                                                  : theme.surfaceBorder,
                                            ),
                                          ),
                                          child: Text(
                                            face.name,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: active
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: theme.primaryText,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: theme.accent,
                                  title: Text(
                                    '24-hour clock format',
                                    style: TextStyle(
                                      color: theme.primaryText,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  value: controller.use24Hour,
                                  onChanged: controller.setUse24Hour,
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: theme.accent,
                                  title: Text(
                                    'OLED pixel-shift protection',
                                    style: TextStyle(
                                      color: theme.primaryText,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Subtle drift every minute to prevent burn-in',
                                    style: TextStyle(
                                      color: theme.secondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                  value: controller.pixelShiftEnabled,
                                  onChanged: controller.setPixelShiftEnabled,
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: theme.accent,
                                  title: Text(
                                    'Auto-launch when charging',
                                    style: TextStyle(
                                      color: theme.primaryText,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Launches StandBy Dock when plugged in (uses notification fallback if overlay is off)',
                                    style: TextStyle(
                                      color: theme.secondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                  value: controller.chargeAutoLaunch,
                                  onChanged: (v) =>
                                      controller.setChargeAutoLaunch(v),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Android permissions
                          LiquidGlassContainer(
                            theme: theme,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'ANDROID PERMISSIONS',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.6,
                                        color: theme.accent,
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: controller.refreshSystemState,
                                      child: Text(
                                        'Refresh',
                                        style: TextStyle(
                                          color: theme.accent,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                _PermissionRow(
                                  title: 'Display over other apps',
                                  subtitle: 'Zero-tap auto-launch when charger connects',
                                  granted: perms.overlayGranted,
                                  theme: theme,
                                  onTap: () =>
                                      controller.requestPermission('overlay'),
                                ),
                                _PermissionRow(
                                  title: 'Notification Listener (Live Media)',
                                  subtitle: 'Spotify / YT Music album art, title, synced timeline & seek',
                                  granted: perms.notificationListenerGranted,
                                  theme: theme,
                                  onTap: () => controller
                                      .requestPermission('notification_listener'),
                                ),
                                _PermissionRow(
                                  title: 'Calendar Access',
                                  subtitle: 'Optional: sync read-only device agenda events',
                                  granted: perms.calendarGranted,
                                  theme: theme,
                                  onTap: () =>
                                      controller.requestPermission('calendar'),
                                ),
                                _PermissionRow(
                                  title: 'Exact Alarms',
                                  subtitle: 'Precision bedside alarms & event reminders',
                                  granted: perms.exactAlarmGranted,
                                  theme: theme,
                                  onTap: () => controller
                                      .requestPermission('exact_alarm'),
                                ),
                                _PermissionRow(
                                  title: 'Notifications',
                                  subtitle: 'Full-screen alarms, dock triggers & reminders',
                                  granted: perms.notificationsGranted,
                                  theme: theme,
                                  onTap: () => controller
                                      .requestPermission('notifications'),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '100% offline • Zero internet permission — reads media sessions locally.',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: theme.breakAccent,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Vibration Motor & Haptics Control
                          LiquidGlassContainer(
                            theme: theme,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.vibration_rounded,
                                      size: 14,
                                      color: theme.accent,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'VIBRATION MOTOR & HAPTICS',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.6,
                                        color: theme.accent,
                                      ),
                                    ),
                                    const Spacer(),
                                    GlassTapScale(
                                      onTap: controller.testVibration,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.accent
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: theme.accent
                                                .withValues(alpha: 0.55),
                                          ),
                                        ),
                                        child: Text(
                                          'Test Motor',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: theme.accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: theme.accent,
                                  title: Text(
                                    'Vibrate with alarm',
                                    style: TextStyle(
                                      color: theme.primaryText,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Drives the phone vibration motor while alarms ring',
                                    style: TextStyle(
                                      color: theme.secondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                  value: controller.alarmVibrateEnabled,
                                  onChanged: (v) {
                                    controller.setAlarmVibrateEnabled(v);
                                    if (v) controller.hapticTap();
                                  },
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: theme.accent,
                                  title: Text(
                                    'Tactile UI haptics',
                                    style: TextStyle(
                                      color: theme.primaryText,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Micro pulses on swipe, buttons, and shred delete',
                                    style: TextStyle(
                                      color: theme.secondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                  value: controller.hapticsEnabled,
                                  onChanged: controller.setHapticsEnabled,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Alarm Vibration Pattern',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: theme.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: AlarmVibrationPattern.values
                                      .map((pattern) {
                                    final selected =
                                        controller.alarmVibrationPattern ==
                                            pattern;
                                    return GlassTapScale(
                                      onTap: () {
                                        controller
                                            .setAlarmVibrationPattern(pattern);
                                        controller.testVibration();
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? theme.accent
                                                  .withValues(alpha: 0.22)
                                              : Colors.white
                                                  .withValues(alpha: 0.05),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: selected
                                                ? theme.accent
                                                : theme.surfaceBorder,
                                          ),
                                        ),
                                        child: Text(
                                          pattern.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: theme.primaryText,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Text(
                                      'Motor Intensity',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: theme.primaryText,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${((controller.vibrationIntensity / 255) * 100).round()}%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: theme.accent,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SliderTheme(
                                  data: SliderThemeData(
                                    activeTrackColor: theme.accent,
                                    thumbColor: theme.accent,
                                    inactiveTrackColor: theme.surfaceBorder,
                                    overlayColor:
                                        theme.accent.withValues(alpha: 0.16),
                                  ),
                                  child: Slider(
                                    min: 40,
                                    max: 255,
                                    value: controller.vibrationIntensity
                                        .toDouble(),
                                    onChanged: (v) => controller
                                        .setVibrationIntensity(v.round()),
                                    onChangeEnd: (_) =>
                                        controller.testVibration(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Developer Insight card
                          LiquidGlassContainer(
                            theme: theme,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.code_rounded,
                                      size: 14,
                                      color: theme.accent,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'DEVELOPER INSIGHT',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.6,
                                        color: theme.accent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: theme.accent.withValues(alpha: 0.16),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: theme.accent.withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: Text(
                                        'G',
                                        style: TextStyle(
                                          fontFamily: 'serif',
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          color: theme.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Gaurav Raj',
                                            style: TextStyle(
                                              fontFamily: 'serif',
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                              color: theme.primaryText,
                                            ),
                                          ),
                                          Text(
                                            '@GJRSM • Linux & Android Developer',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: theme.accentSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Building tactile, OLED-friendly desk displays and Material You utilities — from StandBy Dock on Android to Wayland/Hyprland desk overlays.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.45,
                                    color: theme.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    GlassTapScale(
                                      onTap: () => controller.openExternalUrl(
                                        'https://github.com/GJRSM/standby-dock-android',
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.accent,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.star_rounded,
                                              size: 16,
                                              color: theme.background,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Star on GitHub',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: theme.background,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    GlassTapScale(
                                      onTap: () => controller.openExternalUrl(
                                        'https://github.com/GJRSM',
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.06),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: theme.surfaceBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.open_in_new_rounded,
                                              size: 14,
                                              color: theme.primaryText,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'GitHub Profile',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: theme.primaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          // Developer footer signature
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              children: [
                                Divider(
                                  color:
                                      theme.surfaceBorder.withValues(alpha: 0.35),
                                  indent: 72,
                                  endIndent: 72,
                                  height: 16,
                                ),
                                Text(
                                  'made with love my GJRSM',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                    color: theme.secondaryText
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.theme,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final StandByTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        title,
        style: TextStyle(
          color: theme.primaryText,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: theme.secondaryText, fontSize: 11),
      ),
      trailing: granted
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: theme.breakAccent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.breakAccent.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                'Granted',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: theme.breakAccent,
                ),
              ),
            )
          : TextButton(
              onPressed: onTap,
              child: Text(
                'Grant',
                style: TextStyle(
                  color: theme.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}
