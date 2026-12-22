import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Compact, smooth "dusty wobble to vanish" shred delete animation.
/// 1. Tight micro-wobble tension + razor glint sweep across the row.
/// 2. Soft dissolve into compact drifting dust motes inside the item bounds.
/// 3. Smooth height collapse so neighboring rows glide upward effortlessly.
class ShredAwayItem extends StatefulWidget {
  const ShredAwayItem({
    super.key,
    required this.shredding,
    required this.onShredComplete,
    required this.child,
    this.stripColor,
    this.accentColor,
    this.particleCount = 26,
  });

  final bool shredding;
  final VoidCallback onShredComplete;
  final Widget child;
  final Color? stripColor;
  final Color? accentColor;
  final int particleCount;

  @override
  State<ShredAwayItem> createState() => _ShredAwayItemState();
}

class _ShredAwayItemState extends State<ShredAwayItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_completed) {
          _completed = true;
          widget.onShredComplete();
        }
      });
    if (widget.shredding) {
      _ctrl.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ShredAwayItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shredding && !oldWidget.shredding) {
      _completed = false;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.shredding) return widget.child;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value;

        // Subtle damped micro-wobble during initial 38%
        final wobbleEnv = (1.0 - (t / 0.42).clamp(0.0, 1.0));
        final dx = math.sin(t * math.pi * 11) * 2.6 * wobbleEnv;
        final dy = math.cos(t * math.pi * 9) * 0.9 * wobbleEnv;
        final tilt = math.sin(t * math.pi * 7) * 0.008 * wobbleEnv;

        // Crisp fade & compact shrink
        final dissolveT = ((t - 0.14) / 0.56).clamp(0.0, 1.0);
        final contentOpacity = (1.0 - Curves.easeInQuad.transform(dissolveT)).clamp(0.0, 1.0);
        final contentScale = 1.0 - (dissolveT * 0.045);

        // Smooth height collapse
        final collapseT = Curves.easeInOutCubic.transform(
          ((t - 0.56) / 0.44).clamp(0.0, 1.0),
        );
        final heightFactor = (1.0 - collapseT).clamp(0.0, 1.0);

        return Align(
          alignment: Alignment.topCenter,
          heightFactor: heightFactor,
          child: ClipRect(
            child: Stack(
              children: [
                Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform.rotate(
                    angle: tilt,
                    child: Transform.scale(
                      scale: contentScale,
                      child: Opacity(
                        opacity: contentOpacity,
                        child: child,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _DustyShredPainter(
                        progress: t,
                        particleCount: widget.particleCount,
                        dustColor: widget.stripColor ?? const Color(0xFFCBBBA9),
                        accentColor: widget.accentColor ?? const Color(0xFFD97757),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _DustyShredPainter extends CustomPainter {
  _DustyShredPainter({
    required this.progress,
    required this.particleCount,
    required this.dustColor,
    required this.accentColor,
  });

  final double progress;
  final int particleCount;
  final Color dustColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // 1. Hairline warm sweep across card as it begins to dissolve
    if (progress < 0.55) {
      final sweepT = (progress / 0.55).clamp(0.0, 1.0);
      final x = size.width * sweepT;
      final lineAlpha = math.sin(sweepT * math.pi) * 0.6;
      canvas.drawLine(
        Offset(x, 4),
        Offset(x, size.height - 4),
        Paint()
          ..strokeWidth = 1.4
          ..color = accentColor.withValues(alpha: lineAlpha),
      );
    }

    // 2. Compact fine dust motes wobbling & drifting away smoothly
    final rng = math.Random(1337);
    for (int i = 0; i < particleCount; i++) {
      final rx = rng.nextDouble();
      final ry = rng.nextDouble();
      final rSize = 0.9 + rng.nextDouble() * 2.1;
      final driftX = 8.0 + rng.nextDouble() * 22.0;
      final wobbleFreq = 2.0 + rng.nextDouble() * 4.0;
      final delay = rx * 0.30;

      final localT = ((progress - delay) / 0.66).clamp(0.0, 1.0);
      if (localT <= 0 || localT >= 1.0) continue;

      final ease = Curves.easeOutCubic.transform(localT);
      final px = (rx * size.width) + ease * driftX;
      final py = (ry * size.height) +
          math.sin(localT * math.pi * wobbleFreq + i) * 3.4 -
          ease * (3.0 + (i % 4) * 2.2);

      final fade = math.sin(localT * math.pi).clamp(0.0, 1.0);
      final color = (i % 4 == 0 ? accentColor : dustColor)
          .withValues(alpha: fade * 0.72);

      if (i % 5 == 0) {
        // Tiny soft filament shred
        canvas.drawLine(
          Offset(px - rSize * 1.4, py),
          Offset(px + rSize * 1.4, py + 0.6),
          Paint()
            ..strokeWidth = 1.1
            ..strokeCap = StrokeCap.round
            ..color = color,
        );
      } else {
        canvas.drawCircle(Offset(px, py), rSize, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DustyShredPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
