import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme_presets.dart';

/// Exposed skeletonized mechanical tourbillon watch dial.
/// Driven by real time + live oscillating balance wheel inside an isolated
/// [RepaintBoundary] so surrounding UI remains completely untouched at 60/120fps.
class TourbillonClockWidget extends StatefulWidget {
  const TourbillonClockWidget({
    super.key,
    required this.now,
    required this.theme,
    required this.batteryLevel,
    required this.isCharging,
  });

  final DateTime now;
  final StandByTheme theme;
  final int batteryLevel;
  final bool isCharging;

  @override
  State<TourbillonClockWidget> createState() => _TourbillonClockWidgetState();
}

class _TourbillonClockWidgetState extends State<TourbillonClockWidget>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _phaseSeconds = ValueNotifier<double>(0);
  int _lastFrameMicros = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final micros = elapsed.inMicroseconds;
      // Throttle balance-wheel redraws to ~30fps: silky mechanical sweep with low GPU cost.
      if (micros - _lastFrameMicros >= 33_000) {
        _lastFrameMicros = micros;
        _phaseSeconds.value = micros / 1_000_000.0;
      }
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phaseSeconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 274,
            height: 274,
            child: ValueListenableBuilder<double>(
              valueListenable: _phaseSeconds,
              builder: (_, phase, _) {
                return CustomPaint(
                  painter: _TourbillonPainter(
                    now: widget.now,
                    phaseSeconds: phase,
                    theme: widget.theme,
                    batteryLevel: widget.batteryLevel,
                    isCharging: widget.isCharging,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TourbillonPainter extends CustomPainter {
  _TourbillonPainter({
    required this.now,
    required this.phaseSeconds,
    required this.theme,
    required this.batteryLevel,
    required this.isCharging,
  });

  final DateTime now;
  final double phaseSeconds;
  final StandByTheme theme;
  final int batteryLevel;
  final bool isCharging;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 5;
    final isFullBlack = theme.id == StandByThemeId.fullBlack;

    final brass = theme.id == StandByThemeId.nightCrimson
        ? const Color(0xFF9C2C26)
        : theme.id == StandByThemeId.fullBlack ||
                theme.id == StandByThemeId.pureMono
            ? const Color(0xFF8B909A)
            : const Color(0xFFCFA76E);
    final steel = theme.primaryText.withValues(alpha: 0.72);
    final ruby = theme.id == StandByThemeId.fullBlack
        ? const Color(0xFF9E5A64)
        : const Color(0xFFE03E52);

    // Outer stepped case bezel
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..color = brass.withValues(alpha: isFullBlack ? 0.48 : 0.70),
    );
    canvas.drawCircle(
      c,
      r - 5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = theme.primaryText.withValues(alpha: 0.25),
    );

    // Deep skeletonized mainplate
    canvas.drawCircle(
      c,
      r - 6,
      Paint()..color = isFullBlack ? const Color(0xFF030304) : const Color(0xFF090B0F),
    );

    // Exposed mechanical gear train (background depth layer)
    final smoothSec = now.second + (phaseSeconds % 1.0);
    final mainspringCenter = Offset(c.dx - r * 0.34, c.dy - r * 0.24);
    final intermediateCenter = Offset(c.dx + r * 0.30, c.dy - r * 0.26);
    final smallCenter = Offset(c.dx - r * 0.36, c.dy + r * 0.26);

    _drawGear(
      canvas,
      center: mainspringCenter,
      outerRadius: 34,
      teeth: 18,
      rotation: (phaseSeconds * 0.14),
      color: brass.withValues(alpha: 0.36),
      spokeCount: 5,
      rubyColor: ruby,
    );
    _drawGear(
      canvas,
      center: intermediateCenter,
      outerRadius: 27,
      teeth: 14,
      rotation: -(phaseSeconds * 0.26),
      color: steel.withValues(alpha: 0.34),
      spokeCount: 4,
      rubyColor: ruby,
    );
    _drawGear(
      canvas,
      center: smallCenter,
      outerRadius: 20,
      teeth: 12,
      rotation: (phaseSeconds * 0.42),
      color: brass.withValues(alpha: 0.28),
      spokeCount: 3,
      rubyColor: ruby,
    );

    // Chapter ring + minute ticks
    for (int i = 0; i < 60; i++) {
      final a = (i / 60) * math.pi * 2 - math.pi / 2;
      final isHour = i % 5 == 0;
      final p1 = Offset(
        c.dx + math.cos(a) * (r - (isHour ? 22 : 15)),
        c.dy + math.sin(a) * (r - (isHour ? 22 : 15)),
      );
      final p2 = Offset(
        c.dx + math.cos(a) * (r - 9),
        c.dy + math.sin(a) * (r - 9),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = isHour ? 2.4 : 0.9
          ..strokeCap = StrokeCap.round
          ..color = isHour
              ? theme.primaryText.withValues(alpha: 0.9)
              : theme.secondaryText.withValues(alpha: 0.35),
      );
    }

    // Power-Reserve sub-dial arc at 9–10 o'clock (real device battery %)
    final prCenter = Offset(c.dx - r * 0.42, c.dy + r * 0.02);
    const prR = 25.0;
    final prFrac = (batteryLevel / 100.0).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: prCenter, radius: prR),
      math.pi * 0.65,
      math.pi * 0.95,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = theme.secondaryText.withValues(alpha: 0.22),
    );
    canvas.drawArc(
      Rect.fromCircle(center: prCenter, radius: prR),
      math.pi * 0.65,
      math.pi * 0.95 * prFrac,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = isCharging ? theme.breakAccent : brass,
    );
    final prTp = TextPainter(
      text: TextSpan(
        text: '$batteryLevel%',
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: theme.primaryText.withValues(alpha: 0.85),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    prTp.paint(canvas, Offset(prCenter.dx - prTp.width / 2, prCenter.dy - prTp.height / 2));

    // Date aperture at 3 o'clock
    final dateRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx + r * 0.45, c.dy), width: 32, height: 22),
      const Radius.circular(4),
    );
    canvas.drawRRect(dateRect, Paint()..color = const Color(0xFF14161C));
    canvas.drawRRect(
      dateRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = brass.withValues(alpha: 0.65),
    );
    final dateTp = TextPainter(
      text: TextSpan(
        text: '${now.day}',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: theme.primaryText,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    dateTp.paint(
      canvas,
      Offset(dateRect.center.dx - dateTp.width / 2, dateRect.center.dy - dateTp.height / 2),
    );

    // Flying Tourbillon cage at 6 o'clock (rotates + oscillating balance wheel)
    final tbCenter = Offset(c.dx, c.dy + r * 0.44);
    const tbRadius = 31.0;

    // Aperture rim
    canvas.drawCircle(tbCenter, tbRadius + 2.5, Paint()..color = const Color(0xFF040507));
    canvas.drawCircle(
      tbCenter,
      tbRadius + 2.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = brass.withValues(alpha: 0.72),
    );

    // Rotating escapement wheel inside tourbillon
    _drawGear(
      canvas,
      center: tbCenter,
      outerRadius: 18,
      teeth: 11,
      rotation: (phaseSeconds * 0.9),
      color: brass.withValues(alpha: 0.72),
      spokeCount: 3,
      rubyColor: ruby,
    );

    // Oscillating balance wheel (real 4Hz harmonic swing)
    final swing = math.sin(phaseSeconds * math.pi * 4.0) * 1.15;
    canvas.save();
    canvas.translate(tbCenter.dx, tbCenter.dy);
    canvas.rotate(swing);
    final balPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..color = theme.accent.withValues(alpha: 0.9);
    canvas.drawCircle(Offset.zero, tbRadius - 5, balPaint);
    canvas.drawLine(
      const Offset(-(tbRadius - 5), 0),
      const Offset(tbRadius - 5, 0),
      Paint()
        ..strokeWidth = 1.4
        ..color = steel,
    );
    canvas.restore();

    // Rotating tourbillon carriage bridge (1 revolution / 60s)
    canvas.save();
    canvas.translate(tbCenter.dx, tbCenter.dy);
    canvas.rotate((smoothSec / 60.0) * math.pi * 2);
    canvas.drawLine(
      const Offset(-tbRadius, 0),
      const Offset(tbRadius, 0),
      Paint()
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = steel.withValues(alpha: 0.9),
    );
    // Tiny blued tourbillon seconds pointer
    canvas.drawLine(
      Offset.zero,
      const Offset(0, -(tbRadius - 2)),
      Paint()
        ..strokeWidth = 1.3
        ..color = theme.accent,
    );
    canvas.restore();
    canvas.drawCircle(tbCenter, 3.8, Paint()..color = ruby);

    // Skeleton Breguet-style Hour & Minute hands
    final minute = now.minute + now.second / 60.0;
    final hour = (now.hour % 12) + minute / 60.0;
    final hourAngle = (hour / 12.0) * math.pi * 2 - math.pi / 2;
    final minAngle = (minute / 60.0) * math.pi * 2 - math.pi / 2;
    final secAngle = (now.second / 60.0) * math.pi * 2 - math.pi / 2;

    _drawSkeletonHand(
      canvas: canvas,
      center: c,
      angle: hourAngle,
      length: r * 0.48,
      width: 8.0,
      color: theme.primaryText,
      borderColor: brass,
    );
    _drawSkeletonHand(
      canvas: canvas,
      center: c,
      angle: minAngle,
      length: r * 0.72,
      width: 5.8,
      color: theme.primaryText.withValues(alpha: 0.96),
      borderColor: brass,
    );

    // Main sweeping seconds needle
    final secTip = Offset(
      c.dx + math.cos(secAngle) * (r * 0.80),
      c.dy + math.sin(secAngle) * (r * 0.80),
    );
    final secTail = Offset(
      c.dx - math.cos(secAngle) * 20,
      c.dy - math.sin(secAngle) * 20,
    );
    canvas.drawLine(
      secTail,
      secTip,
      Paint()
        ..color = theme.accent
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );

    // Center ruby jewel cap
    canvas.drawCircle(c, 6.4, Paint()..color = brass);
    canvas.drawCircle(c, 3.6, Paint()..color = ruby);
    canvas.drawCircle(c, 1.4, Paint()..color = theme.primaryText);
  }

  void _drawGear(
    Canvas canvas, {
    required Offset center,
    required double outerRadius,
    required int teeth,
    required double rotation,
    required Color color,
    required int spokeCount,
    required Color rubyColor,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final innerR = outerRadius * 0.82;
    final path = Path();
    for (int i = 0; i < teeth; i++) {
      final a0 = (i / teeth) * math.pi * 2;
      final a1 = ((i + 0.35) / teeth) * math.pi * 2;
      final a2 = ((i + 0.55) / teeth) * math.pi * 2;
      final a3 = ((i + 0.85) / teeth) * math.pi * 2;
      final p0 = Offset(math.cos(a0) * innerR, math.sin(a0) * innerR);
      final p1 = Offset(math.cos(a1) * outerRadius, math.sin(a1) * outerRadius);
      final p2 = Offset(math.cos(a2) * outerRadius, math.sin(a2) * outerRadius);
      final p3 = Offset(math.cos(a3) * innerR, math.sin(a3) * innerR);
      if (i == 0) {
        path.moveTo(p0.dx, p0.dy);
      } else {
        path.lineTo(p0.dx, p0.dy);
      }
      path
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy);
    }
    path.close();

    final gearStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;
    canvas.drawPath(path, gearStroke);
    canvas.drawCircle(Offset.zero, innerR * 0.72, gearStroke);

    for (int s = 0; s < spokeCount; s++) {
      final a = (s / spokeCount) * math.pi * 2;
      canvas.drawLine(
        Offset.zero,
        Offset(math.cos(a) * innerR * 0.72, math.sin(a) * innerR * 0.72),
        gearStroke,
      );
    }
    canvas.drawCircle(Offset.zero, 2.8, Paint()..color = rubyColor.withValues(alpha: 0.75));
    canvas.restore();
  }

  void _drawSkeletonHand({
    required Canvas canvas,
    required Offset center,
    required double angle,
    required double length,
    required double width,
    required Color color,
    required Color borderColor,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(-14, -width * 0.38)
      ..lineTo(length * 0.74, -width * 0.42)
      ..lineTo(length, 0)
      ..lineTo(length * 0.74, width * 0.42)
      ..lineTo(-14, width * 0.38)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..color = color,
    );
    // Luminous tip
    canvas.drawLine(
      Offset(length * 0.64, 0),
      Offset(length - 3, 0),
      Paint()
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = borderColor,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TourbillonPainter oldDelegate) {
    return oldDelegate.phaseSeconds != phaseSeconds ||
        oldDelegate.now.second != now.second ||
        oldDelegate.batteryLevel != batteryLevel ||
        oldDelegate.theme.id != theme.id;
  }
}
