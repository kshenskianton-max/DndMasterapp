import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Настройки: язык, тема, размер текста, копия данных и источники.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});

  final AppStore store;

  /// Импорт заменяет все данные приложения, поэтому нужно подтверждение.
  Future<void> _import(BuildContext context) async {
    final text = await promptText(
      context,
      title: tr(context, 'Вставьте копию', 'Paste backup'),
      label: tr(context, 'Текст JSON', 'JSON text'),
      multiline: true,
    );
    if (text == null || text.trim().isEmpty || !context.mounted) return;
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Заменить все данные?', 'Replace all data?'),
      message: tr(
        context,
        'Текущие кампании будут заменены содержимым копии.',
        'Current campaigns will be replaced by the backup.',
      ),
      confirmLabel: tr(context, 'Заменить', 'Replace'),
    );
    if (!ok || !context.mounted) return;
    final imported = store.importBackup(text.trim());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          imported
              ? tr(context, 'Данные восстановлены', 'Data restored')
              : tr(
                  context,
                  'Не удалось прочитать копию',
                  'Could not read backup',
                ),
        ),
      ),
    );
  }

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
              SectionTitle(title: tr(context, 'Язык', 'Language')),
              SegmentedButton<String>(
                segments: [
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
              SectionTitle(title: tr(context, 'Размер текста', 'Text size')),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment<String>(
                    value: 'normal',
                    label: Text(tr(context, 'Обычный', 'Normal')),
                  ),
                  ButtonSegment<String>(
                    value: 'large',
                    label: Text(tr(context, 'Крупный', 'Large')),
                  ),
                  ButtonSegment<String>(
                    value: 'xlarge',
                    label: Text(tr(context, 'Очень крупный', 'Extra large')),
                  ),
                ],
                selected: {store.textScale},
                onSelectionChanged: (selection) =>
                    store.setTextScale(selection.first),
              ),
              SectionTitle(title: tr(context, 'Резервная копия', 'Backup')),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HintText(
                      tr(
                        context,
                        'Все кампании и настройки копируются в буфер обмена как текст JSON. '
                            'Сохраните его в заметках или облачной папке.',
                        'All campaigns and settings are copied to the clipboard as JSON text. '
                            'Save it in notes or a cloud folder.',
                      ),
                    ),
                    const SizedBox(height: appGap),
                    Wrap(
                      spacing: appGap,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: store.exportBackup()),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  tr(
                                    context,
                                    'Копия скопирована в буфер обмена',
                                    'Backup copied to clipboard',
                                  ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_outlined),
                          label: Text(tr(context, 'Экспорт', 'Export')),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _import(context),
                          icon: const Icon(Icons.paste_outlined),
                          label: Text(tr(context, 'Импорт', 'Import')),
                        ),
                      ],
                    ),
                  ],
                ),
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
                        'существ: dnd.su/bestiary. Русские описания снаряжения: '
                        'палиховский SRD RU (CC-BY-SA 4.0). Подробнее: '
                        'NOTICE.md в папке assets/data.',
                    'Monsters and items: System Reference Document 5.1 '
                        '(© Wizards of the Coast, CC-BY 4.0). Data structure: '
                        '5e-database project (MIT). Russian monster names: '
                        'dnd.su/bestiary. Equipment descriptions: palikhov/srd-dnd-5e-ru (CC-BY-SA 4.0). '
                        'See NOTICE.md in assets/data.',
                  ),
                  style: textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: appGap),
              HintText(
                tr(
                  context,
                  'Правила D&D 5e редакции 2014 года, уровни 1–20. '
                      'Приложение работает без интернета.',
                  'D&D 5e rules, 2014 edition, levels 1–20. '
                      'The app works offline.',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
