import 'package:material_ui/material_ui.dart';

enum StandByThemeId {
  claudeWarm,
  fullBlack,
  liquidGlass,
  solarAmber,
  cyberMint,
  nightCrimson,
  pureMono,
}

class StandByTheme {
  const StandByTheme({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.background,
    required this.surface,
    required this.surfaceBorder,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.accentSecondary,
    required this.breakAccent,
    required this.longBreakAccent,
    required this.meshColors,
    required this.isPrismMesh,
  });

  final StandByThemeId id;
  final String name;
  final String subtitle;
  final Color background;
  final Color surface;
  final Color surfaceBorder;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final Color accentSecondary;
  final Color breakAccent;
  final Color longBreakAccent;
  final List<Color> meshColors;
  final bool isPrismMesh;

  static const List<StandByTheme> presets = [
    StandByTheme(
      id: StandByThemeId.claudeWarm,
      name: 'Claude Warm',
      subtitle: 'Espresso, parchment & terracotta',
      background: Color(0xFF14110E),
      surface: Color(0xFF1D1915),
      surfaceBorder: Color(0x2EF5E6D6),
      primaryText: Color(0xFFF6EFE6),
      secondaryText: Color(0xFFA89B8E),
      accent: Color(0xFFD97757),
      accentSecondary: Color(0xFFE3B389),
      breakAccent: Color(0xFF81AE94),
      longBreakAccent: Color(0xFFB39AC5),
      meshColors: [
        Color(0xFF3E261C),
        Color(0xFF28201A),
        Color(0xFF473123),
        Color(0xFF14110E),
      ],
      isPrismMesh: false,
    ),
    StandByTheme(
      id: StandByThemeId.fullBlack,
      name: 'Full Black',
      subtitle: 'True zero-light OLED',
      background: Color(0xFF000000),
      surface: Color(0xFF09090B),
      surfaceBorder: Color(0xFF1E1E22),
      primaryText: Color(0xFFECECEE),
      secondaryText: Color(0xFF6F6F78),
      accent: Color(0xFFE5E5EA),
      accentSecondary: Color(0xFF9898A0),
      breakAccent: Color(0xFF8EBBAA),
      longBreakAccent: Color(0xFF9E98C2),
      meshColors: [
        Color(0xFF000000),
        Color(0xFF000000),
        Color(0xFF000000),
        Color(0xFF000000),
      ],
      isPrismMesh: false,
    ),
    StandByTheme(
      id: StandByThemeId.liquidGlass,
      name: 'Liquid Glass',
      subtitle: 'Cool frosted slate',
      background: Color(0xFF070A0F),
      surface: Color(0xFF121824),
      surfaceBorder: Color(0x36FFFFFF),
      primaryText: Color(0xFFF4F7FB),
      secondaryText: Color(0xFF9CA8BC),
      accent: Color(0xFF7AD3F6),
      accentSecondary: Color(0xFFAFA2F5),
      breakAccent: Color(0xFF73DEB5),
      longBreakAccent: Color(0xFFC0AEFF),
      meshColors: [
        Color(0xFF163D6E),
        Color(0xFF3E2468),
        Color(0xFF0E4F59),
        Color(0xFF070A0F),
      ],
      isPrismMesh: true,
    ),
    StandByTheme(
      id: StandByThemeId.solarAmber,
      name: 'Solar Amber',
      subtitle: 'Warm golden nightlight',
      background: Color(0xFF0B0702),
      surface: Color(0xFF160F06),
      surfaceBorder: Color(0x38FFB040),
      primaryText: Color(0xFFFFE7BC),
      secondaryText: Color(0xFFBC9662),
      accent: Color(0xFFFFA834),
      accentSecondary: Color(0xFFFF7B52),
      breakAccent: Color(0xFFFFD363),
      longBreakAccent: Color(0xFFE9967A),
      meshColors: [
        Color(0xFF4F2600),
        Color(0xFF281200),
        Color(0xFF663800),
        Color(0xFF0B0702),
      ],
      isPrismMesh: false,
    ),
    StandByTheme(
      id: StandByThemeId.cyberMint,
      name: 'Cyber Mint',
      subtitle: 'Calm sage & mint',
      background: Color(0xFF040A08),
      surface: Color(0xFF0C1512),
      surfaceBorder: Color(0x323AE8B2),
      primaryText: Color(0xFFE8FBF5),
      secondaryText: Color(0xFF7CB4A3),
      accent: Color(0xFF3AE8B2),
      accentSecondary: Color(0xFF5FB8E8),
      breakAccent: Color(0xFF6ACFF2),
      longBreakAccent: Color(0xFF9F8AD6),
      meshColors: [
        Color(0xFF084234),
        Color(0xFF092A3C),
        Color(0xFF05211A),
        Color(0xFF040A08),
      ],
      isPrismMesh: false,
    ),
    StandByTheme(
      id: StandByThemeId.nightCrimson,
      name: 'Night Crimson',
      subtitle: 'Low-light bedside red',
      background: Color(0xFF000000),
      surface: Color(0xFF0E0505),
      surfaceBorder: Color(0x34FF453A),
      primaryText: Color(0xFFFF4D42),
      secondaryText: Color(0xFF9A3530),
      accent: Color(0xFFFF453A),
      accentSecondary: Color(0xFFFF766D),
      breakAccent: Color(0xFFFF8566),
      longBreakAccent: Color(0xFFD94A68),
      meshColors: [
        Color(0xFF260504),
        Color(0xFF120000),
        Color(0xFF300807),
        Color(0xFF000000),
      ],
      isPrismMesh: false,
    ),
    StandByTheme(
      id: StandByThemeId.pureMono,
      name: 'Pure Mono',
      subtitle: 'Editorial high contrast',
      background: Color(0xFF000000),
      surface: Color(0xFF0E0E10),
      surfaceBorder: Color(0x2EFFFFFF),
      primaryText: Color(0xFFFFFFFF),
      secondaryText: Color(0xFF989DA6),
      accent: Color(0xFFFFFFFF),
      accentSecondary: Color(0xFFC5C9D0),
      breakAccent: Color(0xFFD0D4DA),
      longBreakAccent: Color(0xFFA6ACB6),
      meshColors: [
        Color(0xFF18181A),
        Color(0xFF0D0D0F),
        Color(0xFF202024),
        Color(0xFF000000),
      ],
      isPrismMesh: false,
    ),
  ];

  static StandByTheme byIndex(int index) {
    if (index < 0 || index >= presets.length) return presets.first;
    return presets[index];
  }
}
