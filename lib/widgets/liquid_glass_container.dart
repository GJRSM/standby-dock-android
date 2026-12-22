import 'package:material_ui/material_ui.dart';

import '../core/theme_presets.dart';

/// Crisp frosted-glass surface with layered specular highlights and hairline rim.
/// Avoids expensive offscreen [BackdropFilter] passes inside scrolling [PageView]s
/// so page swipes stay locked at 60/120fps on every Android GPU.
class LiquidGlassContainer extends StatelessWidget {
  const LiquidGlassContainer({
    super.key,
    required this.theme,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 26,
    this.accentGlow,
  });

  final StandByTheme theme;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentGlow;

  @override
  Widget build(BuildContext context) {
    final isFullBlack = theme.id == StandByThemeId.fullBlack;
    final borderColor = accentGlow != null
        ? accentGlow!.withValues(alpha: isFullBlack ? 0.55 : 0.44)
        : theme.surfaceBorder;

    final List<Color> fillColors = isFullBlack
        ? const [
            Color(0xFF0A0A0C),
            Color(0xFF040405),
          ]
        : [
            Color.alphaBlend(
              Colors.white.withValues(alpha: theme.isPrismMesh ? 0.08 : 0.045),
              theme.surface.withValues(alpha: theme.isPrismMesh ? 0.24 : 0.16),
            ),
            Color.alphaBlend(
              Colors.black.withValues(alpha: 0.42),
              theme.surface.withValues(alpha: theme.isPrismMesh ? 0.10 : 0.06),
            ),
          ];

    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: fillColors,
          ),
          border: Border.all(color: borderColor, width: 1.05),
          boxShadow: isFullBlack
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.34),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                  if (accentGlow != null)
                    BoxShadow(
                      color: accentGlow!.withValues(alpha: 0.16),
                      blurRadius: 26,
                      spreadRadius: -6,
                    ),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: child,
        ),
      ),
    );
  }
}
