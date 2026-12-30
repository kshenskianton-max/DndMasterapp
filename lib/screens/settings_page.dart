import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Настройки: язык интерфейса, тема и сведения об источниках данных.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(context, 'Настройки', 'Settings'))),
          body: ListView(
            padding: const EdgeInsets.all(appGap),
            children: [
              SectionTitle(title: tr(context, 'Язык интерфейса', 'Language')),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment<String>(
                    value: 'system',
                    label: Text(tr(context, 'Системный', 'System')),
                  ),
                  ButtonSegment<String>(value: 'ru', label: Text('Русский')),
                  ButtonSegment<String>(value: 'en', label: Text('English')),
                ],
                selected: {store.language},
                onSelectionChanged: (selection) =>
                    store.setLanguage(selection.first),
              ),
              SectionTitle(title: tr(context, 'Тема', 'Theme')),
              SegmentedButton<AppThemeMode>(
                segments: [
                  for (final mode in AppThemeMode.values)
                    ButtonSegment<AppThemeMode>(
                      value: mode,
                      label: Text(themeModeLabel(context, mode)),
                    ),
                ],
                selected: {store.theme},
                onSelectionChanged: (selection) =>
                    store.setTheme(selection.first),
              ),
              SectionTitle(
                title: tr(context, 'Источники данных', 'Data sources'),
              ),
              AppCard(
                child: Text(
                  tr(
                    context,
                    'Существа и предметы: System Reference Document 5.1 '
                        '(© Wizards of the Coast, CC-BY 4.0). Структура '
                        'данных: проект 5e-database (MIT). Русские названия '
                        'существ: dnd.su/bestiary. Подробнее: NOTICE.md в '
                        'папке assets/data.',
                    'Monsters and items: System Reference Document 5.1 '
                        '(© Wizards of the Coast, CC-BY 4.0). Data structure: '
                        '5e-database project (MIT). Russian monster names: '
                        'dnd.su/bestiary. See NOTICE.md in assets/data.',
                  ),
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
