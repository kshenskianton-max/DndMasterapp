import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../encounter_presets.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

Future<List<Monster>>? _bestiaryCache;

/// Бестиарий загружается один раз и разделяется между экранами.
Future<List<Monster>> _bestiary() {
  return _bestiaryCache ??= loadBestiary(rootBundle);
}

int _totalCount(List<EncounterEntry> entries) {
  return entries.fold(0, (sum, e) => sum + e.count);
}

/// Вкладка «Заготовки» библиотеки: встроенные наборы и собственные.
class TemplatesView extends StatelessWidget {
  const TemplatesView({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final campaign = store.activeCampaign;
        final textTheme = Theme.of(context).textTheme;
        return Scaffold(
          floatingActionButton: campaign == null
              ? null
              : FloatingActionButton.extended(
                  icon: const Icon(Icons.add),
                  label: Text(tr(context, 'Заготовка', 'Template')),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EncounterTemplatePage(store: store),
                    ),
                  ),
                ),
          body: ListView(
            padding: const EdgeInsets.all(appGap),
            children: [
              SectionTitle(title: tr(context, 'Встроенные', 'Built-in')),
              for (final preset in encounterPresets)
                AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          EncounterPresetPage(store: store, preset: preset),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context, preset.nameRu, preset.nameEn),
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          context,
                          'Существ: ${_totalCount(preset.entries)}',
                          'Creatures: ${_totalCount(preset.entries)}',
                        ),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              SectionTitle(title: tr(context, 'Мои заготовки', 'My templates')),
              if (campaign == null)
                HintText(
                  tr(
                    context,
                    'Создайте кампанию, чтобы сохранять собственные заготовки',
                    'Create a campaign to save your own templates',
                  ),
                )
              else if (campaign.templates.isEmpty)
                HintText(tr(context, 'Заготовок пока нет', 'No templates yet'))
              else
                for (final template in campaign.templates)
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => EncounterTemplatePage(
                          store: store,
                          templateId: template.id,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(template.name, style: textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          tr(
                            context,
                            'Существ: ${_totalCount(template.entries)}',
                            'Creatures: ${_totalCount(template.entries)}',
                          ),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

/// Состав встроенной заготовки и копирование её в кампанию.
class EncounterPresetPage extends StatelessWidget {
  const EncounterPresetPage({
    super.key,
    required this.store,
    required this.preset,
  });

  final AppStore store;
  final EncounterPreset preset;

  @override
  Widget build(BuildContext context) {
    final name = tr(context, preset.nameRu, preset.nameEn);
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: FutureBuilder<List<Monster>>(
        future: _bestiary(),
        builder: (context, snapshot) {
          final monsters = snapshot.data;
          if (monsters == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(appGap),
            children: [
              for (final entry in preset.entries)
                ListTile(
                  title: Text(
                    _monsterTitle(context, monsters, entry.monsterId),
                  ),
                  trailing: Text('× ${entry.count}'),
                ),
              const SizedBox(height: appGap),
              FilledButton.icon(
                icon: const Icon(Icons.copy_outlined),
                label: Text(
                  tr(context, 'Копировать в кампанию', 'Copy to campaign'),
                ),
                onPressed: store.activeCampaign == null
                    ? null
                    : () {
                        store.saveTemplate(
                          EncounterTemplate(
                            id: newId(),
                            name: name,
                            entries: preset.entries,
                          ),
                        );
                        Navigator.of(context).pop();
                      },
              ),
              if (store.activeCampaign == null)
                HintText(
                  tr(
                    context,
                    'Сначала создайте кампанию',
                    'Create a campaign first',
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

String _monsterTitle(BuildContext context, List<Monster> monsters, String id) {
  for (final m in monsters) {
    if (m.id == id) return monsterName(context, m);
  }
  return id;
}

/// Создание и редактирование собственной заготовки.
class EncounterTemplatePage extends StatefulWidget {
  const EncounterTemplatePage({
    super.key,
    required this.store,
    this.templateId,
  });

  final AppStore store;
  final String? templateId;

  @override
  State<EncounterTemplatePage> createState() => _EncounterTemplatePageState();
}

class _EncounterTemplatePageState extends State<EncounterTemplatePage> {
  late final EncounterTemplate? _initial = _find();
  late final TextEditingController _name = TextEditingController(
    text: _initial?.name ?? '',
  );
  late final TextEditingController _notes = TextEditingController(
    text: _initial?.notes ?? '',
  );
  late List<EncounterEntry> _entries = [...?_initial?.entries];

  EncounterTemplate? _find() {
    final id = widget.templateId;
    if (id == null) return null;
    for (final t in widget.store.activeCampaign?.templates ?? const []) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addMonster() async {
    final monster = await Navigator.of(context).push<Monster>(
      MaterialPageRoute<Monster>(builder: (_) => const MonsterPickerPage()),
    );
    if (monster == null) return;
    setState(() {
      final index = _entries.indexWhere((e) => e.monsterId == monster.id);
      if (index < 0) {
        _entries = [
          ..._entries,
          EncounterEntry(monsterId: monster.id, count: 1),
        ];
      } else {
        _entries = [
          for (var i = 0; i < _entries.length; i++)
            i == index
                ? _entries[i].copyWith(count: _entries[i].count + 1)
                : _entries[i],
        ];
      }
    });
  }

  void _changeCount(int index, int delta) {
    final next = _entries[index].count + delta;
    setState(() {
      if (next <= 0) {
        _entries = [
          for (var i = 0; i < _entries.length; i++)
            if (i != index) _entries[i],
        ];
      } else {
        _entries = [
          for (var i = 0; i < _entries.length; i++)
            i == index ? _entries[i].copyWith(count: next) : _entries[i],
        ];
      }
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    widget.store.saveTemplate(
      EncounterTemplate(
        id: widget.templateId ?? newId(),
        name: name,
        notes: _notes.text,
        entries: _entries,
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final id = widget.templateId;
    if (id == null) return;
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить заготовку?', 'Delete template?'),
      message: _name.text,
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    widget.store.deleteTemplate(id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isNew = widget.templateId == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew
              ? tr(context, 'Новая заготовка', 'New template')
              : tr(context, 'Заготовка', 'Template'),
        ),
        actions: [
          if (!isNew)
            IconButton(
              tooltip: tr(context, 'Удалить', 'Delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          IconButton(
            tooltip: tr(context, 'Сохранить', 'Save'),
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: FutureBuilder<List<Monster>>(
        future: _bestiary(),
        builder: (context, snapshot) {
          final monsters = snapshot.data ?? const <Monster>[];
          return ListView(
            padding: const EdgeInsets.all(appGap),
            children: [
              TextField(
                controller: _name,
                autofocus: isNew,
                decoration: InputDecoration(
                  labelText: tr(context, 'Название', 'Title'),
                ),
              ),
              const SizedBox(height: appGap),
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: tr(context, 'Заметки', 'Notes'),
                  alignLabelWithHint: true,
                ),
              ),
              SectionTitle(title: tr(context, 'Существа', 'Creatures')),
              if (_entries.isEmpty)
                HintText(tr(context, 'Существ пока нет', 'No creatures yet')),
              for (var i = 0; i < _entries.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _monsterTitle(context, monsters, _entries[i].monsterId),
                  ),
                  subtitle: snapshot.hasData
                      ? null
                      : Text(
                          tr(context, 'Загрузка…', 'Loading…'),
                          style: textTheme.bodySmall,
                        ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: tr(context, 'Меньше', 'Less'),
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => _changeCount(i, -1),
                      ),
                      Text('${_entries[i].count}'),
                      IconButton(
                        tooltip: tr(context, 'Больше', 'More'),
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => _changeCount(i, 1),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: appGap),
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'Добавить существо', 'Add creature')),
                onPressed: _addMonster,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Выбор существа из бестиария. Возвращает выбранного монстра.
class MonsterPickerPage extends StatefulWidget {
  const MonsterPickerPage({super.key});

  @override
  State<MonsterPickerPage> createState() => _MonsterPickerPageState();
}

class _MonsterPickerPageState extends State<MonsterPickerPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Выбор существа', 'Choose creature')),
      ),
      body: FutureBuilder<List<Monster>>(
        future: _bestiary(),
        builder: (context, snapshot) {
          final all = snapshot.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final q = _query.trim().toLowerCase();
          final visible = [
            for (final m in all)
              if (q.isEmpty ||
                  m.name.toLowerCase().contains(q) ||
                  m.nameRu.toLowerCase().contains(q))
                m,
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(appGap),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: tr(context, 'Поиск существ', 'Search monsters'),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final monster = visible[index];
                    return ListTile(
                      title: Text(monsterName(context, monster)),
                      trailing: Text('CR ${crLabel(monster.cr)}'),
                      onTap: () => Navigator.of(context).pop(monster),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
