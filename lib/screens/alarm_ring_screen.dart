import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../widgets/ambient_prism_mesh.dart';
import '../widgets/glass_tap_scale.dart';

class AlarmRingScreen extends StatelessWidget {
  const AlarmRingScreen({
    super.key,
    required this.controller,
  });

  final DockController controller;

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    final now = controller.now;
    final h = controller.use24Hour
        ? now.hour.toString().padLeft(2, '0')
        : (now.hour % 12 == 0 ? 12 : now.hour % 12).toString();
    final m = now.minute.toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: theme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AmbientPrismMesh(theme: theme, overrideAccent: theme.accent),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.alarm_on_rounded,
                    size: 46,
                    color: theme.accent,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    controller.ringingAlarmLabel,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: theme.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$h:$m',
                    style: TextStyle(
                      fontSize: 92,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -2,
                      color: theme.primaryText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GlassTapScale(
                        onTap: controller.snoozeRingingAlarm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: theme.surfaceBorder),
                          ),
                          child: Text(
                            'Snooze 9 min',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: theme.primaryText,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      GlassTapScale(
                        onTap: controller.dismissRingingAlarm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: theme.accent,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Text(
                            'Dismiss',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: theme.background,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
