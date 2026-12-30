import 'package:flutter/painting.dart' show TextScaler;
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'models.dart';
import 'screens/home_shell.dart';
import 'store.dart';
import 'theme.dart';

/// Корневой виджет приложения.
class DndMasterApp extends StatelessWidget {
  const DndMasterApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ValueListenableBuilder<AppThemeMode>(
          valueListenable: store.themeListenable,
          builder: (context, mode, _) {
            return MaterialApp(
              onGenerateTitle: (context) =>
                  AppLocalizations.of(context).appTitle,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: store.language == 'system'
                  ? null
                  : Locale(store.language),
              theme: buildAppTheme(mode),
              builder: (context, child) {
                final media = MediaQuery.of(context);
                final factor = switch (store.textScale) {
                  'large' => 1.15,
                  'xlarge' => 1.3,
                  _ => 1.0,
                };
                return MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(factor),
                  ),
                  child: child!,
                );
              },
              home: HomeShell(store: store),
            );
          },
        );
      },
    );
  }
}
