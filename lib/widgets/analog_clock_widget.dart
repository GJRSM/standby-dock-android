import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme_presets.dart';

/// Refined classic dress watch analog dial with tapered hands,
/// minute chapter track, raised 12/3/6/9 batons, and live date window.
class AnalogClockWidget extends StatelessWidget {
  const AnalogClockWidget({
    super.key,
    required this.now,
    required this.theme,
  });

  final DateTime now;
  final StandByTheme theme;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 268,
            height: 268,
            child: CustomPaint(
              painter: _AnalogDialPainter(
                now: now,
                theme: theme,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnalogDialPainter extends CustomPainter {
  _AnalogDialPainter({
    required this.now,
    required this.theme,
  });

  final DateTime now;
  final StandByTheme theme;

  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 6;
    final isFullBlack = theme.id == StandByThemeId.fullBlack;

    // Outer bezel ring
    final bezelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = theme.surfaceBorder.withValues(alpha: isFullBlack ? 0.9 : 0.72);
    canvas.drawCircle(c, r, bezelPaint);

    // Dial face
    final facePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.35),
        radius: 1.0,
        colors: isFullBlack
            ? const [Color(0xFF0A0A0C), Color(0xFF000000)]
            : [
                Color.alphaBlend(
                  theme.primaryText.withValues(alpha: 0.055),
                  const Color(0xFF0E1016),
                ),
                const Color(0xFF050609),
              ],
      ).createShader(Rect.fromCircle(center: c, radius: r - 2));
    canvas.drawCircle(c, r - 2, facePaint);

    // Inner subtle ring
    canvas.drawCircle(
      c,
      r - 22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = theme.secondaryText.withValues(alpha: 0.16),
    );

    // 60 ticks
    for (int i = 0; i < 60; i++) {
      final angle = (i / 60) * math.pi * 2 - math.pi / 2;
      final isHour = i % 5 == 0;
      final isCardinal = i % 15 == 0;
      final outer = r - 9;
      final inner = isCardinal
          ? r - 26
          : isHour
              ? r - 20
              : r - 14;
      final p1 = Offset(c.dx + math.cos(angle) * inner, c.dy + math.sin(angle) * inner);
      final p2 = Offset(c.dx + math.cos(angle) * outer, c.dy + math.sin(angle) * outer);

      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isCardinal ? 3.4 : isHour ? 2.1 : 0.9
        ..color = isCardinal
            ? theme.primaryText
            : isHour
                ? theme.primaryText.withValues(alpha: 0.78)
                : theme.secondaryText.withValues(alpha: 0.36);
      canvas.drawLine(p1, p2, paint);
    }

    // Minimal brand mark at 12
    final brandTp = TextPainter(
      text: TextSpan(
        text: 'STANDBY',
        style: TextStyle(
          fontSize: 8.5,
          letterSpacing: 2.6,
          fontWeight: FontWeight.w700,
          color: theme.secondaryText.withValues(alpha: 0.65),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    brandTp.paint(canvas, Offset(c.dx - brandTp.width / 2, c.dy - r * 0.44));

    // Date window at 3 o'clock
    final dateRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx + r * 0.45, c.dy), width: 46, height: 22),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      dateRect,
      Paint()..color = Colors.black.withValues(alpha: 0.65),
    );
    canvas.drawRRect(
      dateRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = theme.surfaceBorder.withValues(alpha: 0.7),
    );
    final dayCode = _days[(now.weekday - 1).clamp(0, 6)];
    final dateTp = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$dayCode ',
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w600,
              color: theme.secondaryText,
            ),
          ),
          TextSpan(
            text: '${now.day}',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: theme.primaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    dateTp.paint(
      canvas,
      Offset(dateRect.center.dx - dateTp.width / 2, dateRect.center.dy - dateTp.height / 2),
    );

    // Hands angles
    final second = now.second;
    final minute = now.minute + second / 60.0;
    final hour = (now.hour % 12) + minute / 60.0;

    final hourAngle = (hour / 12.0) * math.pi * 2 - math.pi / 2;
    final minAngle = (minute / 60.0) * math.pi * 2 - math.pi / 2;
    final secAngle = (second / 60.0) * math.pi * 2 - math.pi / 2;

    // Tapered Hour Hand
    _drawTaperedHand(
      canvas: canvas,
      center: c,
      angle: hourAngle,
      length: r * 0.50,
      tail: 12,
      baseWidth: 7.4,
      tipWidth: 2.8,
      color: theme.primaryText,
    );

    // Tapered Minute Hand
    _drawTaperedHand(
      canvas: canvas,
      center: c,
      angle: minAngle,
      length: r * 0.74,
      tail: 16,
      baseWidth: 5.4,
      tipWidth: 1.8,
      color: theme.primaryText.withValues(alpha: 0.94),
    );

    // Accent Seconds Hand with counterweight
    final secEnd = Offset(
      c.dx + math.cos(secAngle) * (r * 0.80),
      c.dy + math.sin(secAngle) * (r * 0.80),
    );
    final secTail = Offset(
      c.dx - math.cos(secAngle) * 22,
      c.dy - math.sin(secAngle) * 22,
    );
    canvas.drawLine(
      secTail,
      secEnd,
      Paint()
        ..color = theme.accent
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(secTail, 3.2, Paint()..color = theme.accent);

    // Center jewel pin
    canvas.drawCircle(c, 5.4, Paint()..color = theme.accent);
    canvas.drawCircle(c, 2.2, Paint()..color = theme.background);
  }

  void _drawTaperedHand({
    required Canvas canvas,
    required Offset center,
    required double angle,
    required double length,
    required double tail,
    required double baseWidth,
    required double tipWidth,
    required Color color,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(-tail, -baseWidth * 0.36)
      ..lineTo(length, -tipWidth / 2)
      ..lineTo(length + 4, 0)
      ..lineTo(length, tipWidth / 2)
      ..lineTo(-tail, baseWidth * 0.36)
      ..close();
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AnalogDialPainter oldDelegate) {
    return oldDelegate.now.second != now.second ||
        oldDelegate.now.minute != now.minute ||
        oldDelegate.now.hour != now.hour ||
        oldDelegate.theme.id != theme.id;
  }
}
