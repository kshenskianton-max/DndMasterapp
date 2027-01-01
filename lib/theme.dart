import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';
import 'models.dart';

/// Набор цветов одной темы. Тёмная тема — токены EasySheet Master.
/// Светлая тема — инверсия тех же ролей (в ТЗ не описана, см. отчёт).
class _Palette {
  const _Palette({
    required this.bg,
    required this.s1,
    required this.s2,
    required this.s3,
    required this.line,
    required this.pill,
    required this.ink,
    required this.t2,
    required this.mu,
    required this.fabInk,
  });

  final Color bg;
  final Color s1;
  final Color s2;
  final Color s3;
  final Color line;
  final Color pill;
  final Color ink;
  final Color t2;
  final Color mu;
  final Color fabInk;
}

const _darkPalette = _Palette(
  bg: EsColors.bg,
  s1: EsColors.s1,
  s2: EsColors.s2,
  s3: EsColors.s3,
  line: EsColors.line,
  pill: EsColors.pill,
  ink: EsColors.ink,
  t2: EsColors.t2,
  mu: EsColors.mu,
  fabInk: EsColors.fabInk,
);

const _lightPalette = _Palette(
  bg: Color(0xFFF7F7F9),
  s1: Color(0xFFFFFFFF),
  s2: Color(0xFFEFEFF2),
  s3: Color(0xFFE4E4EA),
  line: Color(0xFFDCDCE3),
  pill: Color(0xFFE4E4EA),
  ink: Color(0xFF121214),
  t2: Color(0xFF4B4C54),
  mu: Color(0xFF7D7F89),
  fabInk: Color(0xFFFFFFFF),
);

ThemeData buildAppTheme(AppThemeMode mode) {
  final isDark = mode == AppThemeMode.dark;
  final brightness = isDark ? Brightness.dark : Brightness.light;
  final p = isDark ? _darkPalette : _lightPalette;

  final scheme = ColorScheme.fromSeed(seedColor: p.ink, brightness: brightness)
      .copyWith(
        primary: p.ink,
        onPrimary: p.fabInk,
        secondary: p.ink,
        onSecondary: p.fabInk,
        surface: p.bg,
        onSurface: p.ink,
        onSurfaceVariant: p.t2,
        surfaceContainerLow: p.s1,
        surfaceContainer: p.s1,
        surfaceContainerHigh: p.s2,
        surfaceContainerHighest: p.s3,
        outline: p.mu,
        outlineVariant: p.line,
        secondaryContainer: p.pill,
        onSecondaryContainer: p.ink,
        error: EsColors.red,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    fontFamily: EsType.fontFamily,
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: EsType.screenTitle.copyWith(color: p.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.bg,
      indicatorColor: p.pill,
      height: EsSpace.navHeight,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: selected ? p.ink : EsColors.navInactive,
        );
      }),
    ),
  );
}
