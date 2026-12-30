import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

Character? _findCharacter(AppStore store, String id) {
  final campaign = store.activeCampaign;
  if (campaign == null) return null;
  for (final character in campaign.characters) {
    if (character.id == id) return character;
  }
  return null;
}

/// Создание и редактирование персонажа.
class CharacterEditPage extends StatefulWidget {
  const CharacterEditPage({super.key, required this.store, this.character});

  final AppStore store;
  final Character? character;

  @override
  State<CharacterEditPage> createState() => _CharacterEditPageState();
}

class _CharacterEditPageState extends State<CharacterEditPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.character?.name ?? '',
  );
  late String _classKey = widget.character?.classKey ?? dndClasses.first.key;
  late int _startLevel = widget.character?.level ?? 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final existing = widget.character;
    if (existing == null) {
      widget.store.addCharacter(
        Character(
          id: newId(),
          name: name,
          classKey: _classKey,
          level: _startLevel,
          xp: xpThresholds[_startLevel - 1],
        ),
      );
    } else {
      widget.store.updateCharacter(
        existing.copyWith(name: name, classKey: _classKey),
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.character == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew
              ? tr(context, 'Новый персонаж', 'New character')
              : tr(context, 'Редактирование', 'Edit'),
        ),
        actions: [
          IconButton(
            tooltip: tr(context, 'Сохранить', 'Save'),
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          TextField(
            controller: _name,
            autofocus: isNew,
            decoration: InputDecoration(
              labelText: tr(context, 'Имя', 'Name'),
            ),
          ),
          const SizedBox(height: appGap),
          DropdownButtonFormField<String>(
            initialValue: _classKey,
            decoration: InputDecoration(
              labelText: tr(context, 'Класс', 'Class'),
            ),
            items: [
              for (final info in dndClasses)
                DropdownMenuItem<String>(
                  value: info.key,
                  child: Text(classLabel(context, info.key)),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _classKey = value);
            },
          ),
          if (isNew) ...[
            const SizedBox(height: appGap),
            DropdownButtonFormField<int>(
              initialValue: _startLevel,
              decoration: InputDecoration(
                labelText: tr(context, 'Стартовый уровень', 'Starting level'),
              ),
              items: [
                for (var level = 1; level <= maxCharacterLevel; level++)
                  DropdownMenuItem<int>(value: level, child: Text('$level')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _startLevel = value);
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Карточка персонажа: опыт, уровень, история опыта.
class CharacterPage extends StatelessWidget {
  const CharacterPage({
    super.key,
    required this.store,
    required this.characterId,
  });

  final AppStore store;
  final String characterId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final character = _findCharacter(store, characterId);
        final mode = store.activeCampaign?.levelMode ?? LevelMode.xp;
        if (character == null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.person_off_outlined,
              message: tr(context, 'Персонаж удалён', 'Character deleted'),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(character.name),
            actions: [
              IconButton(
                tooltip: tr(context, 'Редактировать', 'Edit'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CharacterEditPage(
                      store: store,
                      character: character,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Удалить', 'Delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, character),
              ),
            ],
          ),
          body: _CharacterBody(
            store: store,
            character: character,
            mode: mode,
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, Character character) async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить персонажа?', 'Delete character?'),
      message: character.name,
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    store.deleteCharacter(character.id);
    if (context.mounted) Navigator.of(context).pop();
  }
}

class _CharacterBody extends StatelessWidget {
  const _CharacterBody({
    required this.store,
    required this.character,
    required this.mode,
  });

  final AppStore store;
  final Character character;
  final LevelMode mode;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final next = xpToNextLevel(character);
    final history = character.xpLog.reversed.toList();
    return ListView(
      padding: const EdgeInsets.all(appGap),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                classLabel(context, character.classKey),
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: appGap),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${tr(context, 'Уровень', 'Level')} ${character.level}',
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  Text(
                    '${character.xp} XP',
                    style: textTheme.titleMedium,
                  ),
                ],
              ),
              if (mode == LevelMode.xp) ...[
                const SizedBox(height: appGap),
                LinearProgressIndicator(value: xpProgress(character)),
                const SizedBox(height: 4),
                HintText(
                  next == null
                      ? tr(context, 'Максимальный уровень', 'Max level')
                      : tr(
                          context,
                          'До следующего уровня: $next XP',
                          'To next level: $next XP',
                        ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: appGap),
        Wrap(
          spacing: appGap,
          runSpacing: appGap,
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(tr(context, 'Опыт', 'XP')),
              onPressed: () => _changeXp(context),
            ),
            if (mode == LevelMode.milestone) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.remove),
                label: Text(tr(context, 'Уровень', 'Level')),
                onPressed: character.level <= 1
                    ? null
                    : () => store.setCharacterLevel(
                        character.id,
                        character.level - 1,
                        tr(context, 'Уровень понижен', 'Level lowered'),
                      ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.trending_up),
                label: Text(tr(context, 'Уровень', 'Level')),
                onPressed: character.level >= maxCharacterLevel
                    ? null
                    : () => store.setCharacterLevel(
                        character.id,
                        character.level + 1,
                        tr(context, 'Уровень повышен', 'Level raised'),
                      ),
              ),
            ],
          ],
        ),
        SectionTitle(title: tr(context, 'История опыта', 'XP history')),
        if (history.isEmpty)
          HintText(tr(context, 'Записей пока нет', 'No entries yet')),
        for (final entry in history)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  child: Text(
                    entry.amount == 0
                        ? '—'
                        : '${entry.amount > 0 ? '+' : ''}${entry.amount}',
                    style: textTheme.titleSmall,
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.reason.isEmpty
                        ? tr(context, 'Без причины', 'No reason')
                        : entry.reason,
                  ),
                ),
                HintText(formatDateTime(entry.at)),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _changeXp(BuildContext context) async {
    final change = await showXpDialog(
      context,
      title: tr(context, 'Изменить опыт', 'Change XP'),
    );
    if (change == null) return;
    store.applyXp(character.id, change.amount, change.reason);
  }
}
