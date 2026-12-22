import 'package:material_ui/material_ui.dart';

import '../core/theme_presets.dart';

/// Zero-jank ambient background using hardware-composited radial glow layers
/// inside a [RepaintBoundary] instead of redrawing full-screen shaders at 60-120fps.
class AmbientPrismMesh extends StatelessWidget {
  const AmbientPrismMesh({
    super.key,
    required this.theme,
    this.overrideAccent,
  });

  final StandByTheme theme;
  final Color? overrideAccent;

  @override
  Widget build(BuildContext context) {
    if (theme.id == StandByThemeId.fullBlack) {
      return const ColoredBox(color: Color(0xFF000000));
    }

    final c = theme.meshColors;
    final alphaScale = theme.id == StandByThemeId.pureMono ? 0.18 : 0.42;
    final orbTwo = overrideAccent ?? c[1];

    return RepaintBoundary(
      child: ColoredBox(
        color: theme.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _GlowOrb(
              alignment: const Alignment(-0.82, -0.58),
              color: c[0].withValues(alpha: 0.58 * alphaScale),
              radius: 1.05,
            ),
            _GlowOrb(
              alignment: const Alignment(0.78, -0.42),
              color: orbTwo.withValues(
                alpha: (overrideAccent != null ? 0.36 : 0.48) * alphaScale,
              ),
              radius: 0.98,
            ),
            _GlowOrb(
              alignment: const Alignment(0.18, 0.92),
              color: c[2].withValues(alpha: 0.42 * alphaScale),
              radius: 1.12,
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.alignment,
    required this.color,
    required this.radius,
  });

  final Alignment alignment;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: alignment,
          radius: radius,
          colors: [
            color,
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
