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
              home: HomeShell(store: store),
            );
          },
        );
      },
    );
  }
}
