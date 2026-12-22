import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../core/theme_presets.dart';
import 'analog_clock_widget.dart';
import 'tourbillon_clock_widget.dart';

class ClockFacesWidget extends StatelessWidget {
  const ClockFacesWidget({
    super.key,
    required this.face,
    required this.now,
    required this.theme,
    required this.use24Hour,
    required this.batteryLevel,
    required this.isCharging,
  });

  final ClockFace face;
  final DateTime now;
  final StandByTheme theme;
  final bool use24Hour;
  final int batteryLevel;
  final bool isCharging;

  String get _hourStr {
    final h = use24Hour ? now.hour : (now.hour % 12 == 0 ? 12 : now.hour % 12);
    return h.toString().padLeft(2, '0');
  }

  String get _minStr => now.minute.toString().padLeft(2, '0');
  String get _period => now.hour >= 12 ? 'PM' : 'AM';

  String get _dateLine {
    const days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final d = days[(now.weekday - 1).clamp(0, 6)];
    final m = months[(now.month - 1).clamp(0, 11)];
    return '$d, $m ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    switch (face) {
      case ClockFace.floatDuoTone:
        return _buildFloatDuoTone();
      case ClockFace.editorialSerif:
        return _buildEditorialSerif();
      case ClockFace.splitFlap:
        return _buildSplitFlap();
      case ClockFace.radialBattery:
        return _buildRadialBattery();
      case ClockFace.analogClassic:
        return AnalogClockWidget(now: now, theme: theme);
      case ClockFace.mechanicalTourbillon:
        return TourbillonClockWidget(
          now: now,
          theme: theme,
          batteryLevel: batteryLevel,
          isCharging: isCharging,
        );
    }
  }

  Widget _buildFloatDuoTone() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _dateLine,
          style: TextStyle(
            fontSize: 13,
            letterSpacing: 3.2,
            fontWeight: FontWeight.w600,
            color: theme.secondaryText,
          ),
        ),
        const SizedBox(height: 6),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _hourStr,
                  style: TextStyle(
                    fontSize: 122,
                    height: 0.88,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -4,
                    color: theme.primaryText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  _minStr,
                  style: TextStyle(
                    fontSize: 122,
                    height: 0.88,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -4,
                    color: theme.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!use24Hour) ...[
          const SizedBox(height: 4),
          Text(
            _period,
            style: TextStyle(
              fontSize: 13,
              letterSpacing: 2.6,
              fontWeight: FontWeight.w700,
              color: theme.accent.withValues(alpha: 0.85),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditorialSerif() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _dateLine,
          style: TextStyle(
            fontSize: 14,
            letterSpacing: 4.0,
            fontWeight: FontWeight.w500,
            color: theme.accent,
          ),
        ),
        const SizedBox(height: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$_hourStr:$_minStr',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 118,
                fontWeight: FontWeight.w600,
                letterSpacing: -2,
                color: theme.primaryText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 1.5,
              color: theme.secondaryText.withValues(alpha: 0.45),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                use24Hour ? ':${now.second.toString().padLeft(2, '0')}' : _period,
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 15,
                  letterSpacing: 2.2,
                  color: theme.secondaryText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Container(
              width: 28,
              height: 1.5,
              color: theme.secondaryText.withValues(alpha: 0.45),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSplitFlap() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _dateLine,
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 3.0,
            fontWeight: FontWeight.w600,
            color: theme.secondaryText,
          ),
        ),
        const SizedBox(height: 16),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _FlipCard(value: _hourStr, theme: theme, subLabel: use24Hour ? '24H' : _period),
                const SizedBox(width: 14),
                _FlipCard(
                  value: _minStr,
                  theme: theme,
                  accentText: true,
                  subLabel: now.second.toString().padLeft(2, '0'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRadialBattery() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 256,
              height: 256,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(256, 256),
                    painter: _RadialGaugePainter(
                      progress: (batteryLevel / 100.0).clamp(0.0, 1.0),
                      trackColor: theme.surfaceBorder.withValues(alpha: 0.35),
                      accentColor: isCharging ? theme.breakAccent : theme.accent,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'BATTERY LEVEL',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w700,
                          color: theme.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$_hourStr:$_minStr',
                        style: TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                          color: theme.primaryText,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCharging ? Icons.bolt_rounded : Icons.battery_std_rounded,
                            size: 16,
                            color: isCharging ? theme.breakAccent : theme.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$batteryLevel%',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isCharging ? theme.breakAccent : theme.accent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _dateLine,
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.8,
                          color: theme.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.value,
    required this.theme,
    required this.subLabel,
    this.accentText = false,
  });

  final String value;
  final StandByTheme theme;
  final String subLabel;
  final bool accentText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 146,
      height: 166,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1C1F26).withValues(alpha: 0.92),
            const Color(0xFF101217).withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(color: theme.surfaceBorder, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 94,
              fontWeight: FontWeight.w800,
              letterSpacing: -3,
              color: accentText ? theme.accent : theme.primaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          // Center split-flap hinge line
          Container(
            height: 2.4,
            width: double.infinity,
            color: Colors.black.withValues(alpha: 0.72),
          ),
          Positioned(
            bottom: 10,
            right: 12,
            child: Text(
              subLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: theme.secondaryText.withValues(alpha: 0.8),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialGaugePainter extends CustomPainter {
  _RadialGaugePainter({
    required this.progress,
    required this.trackColor,
    required this.accentColor,
  });

  final double progress;
  final Color trackColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 14;
    const strokeWidth = 12.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}
