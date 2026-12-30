import 'package:material_ui/material_ui.dart';

import 'models.dart';

const Color _accentSeed = Color(0xFF5C4B8A);

/// Монохромная база: тональная палитра без выраженного оттенка.
const Color _neutralSeed = Color(0xFF777777);

ThemeData buildAppTheme(AppThemeMode mode) {
  return switch (mode) {
    AppThemeMode.dark => _build(_accentSeed, Brightness.dark),
    AppThemeMode.light => _build(_accentSeed, Brightness.light),
    AppThemeMode.neutralLight => _build(_neutralSeed, Brightness.light),
    AppThemeMode.neutralDark => _build(_neutralSeed, Brightness.dark),
  };
}

ThemeData _build(Color seed, Brightness brightness) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ),
  );
}
