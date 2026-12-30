import 'package:material_ui/material_ui.dart';

import 'models.dart';

const Color _accentSeed = Color(0xFF5C4B8A);

ThemeData buildAppTheme(AppThemeMode mode) {
  final brightness = switch (mode) {
    AppThemeMode.dark => Brightness.dark,
    AppThemeMode.light => Brightness.light,
  };
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _accentSeed,
      brightness: brightness,
    ),
  );
}
