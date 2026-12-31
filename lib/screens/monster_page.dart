import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../widgets.dart';
import 'favorite_button.dart';
import '../store.dart';

const List<String> _abilityNames = ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'];

/// Карточка существа: компактные данные сверху, способности — по нажатию.
class MonsterPage extends StatelessWidget {
  const MonsterPage({super.key, required this.monster, this.store});

  final Monster monster;

  /// Если передан, на странице есть избранное.
  final AppStore? store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    // Русский перевод показываем только при русском интерфейсе.
    final ru = Localizations.localeOf(context).languageCode == 'ru'
        ? monster.ru
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(monsterName(context, monster)),
        actions: [
          if (store != null)
            FavoriteButton(store: store!, itemKey: monsterKey(monster.id)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          if (ru != null) ...[
            Text(
              'Перевод не вычитан: сверяйте с английским текстом SRD 5.1.',
              style: textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: appGap),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ru != null
                      ? ru.typeRu
                      : '${sizeLabel(context, monster.size)} '
                            '${typeLabel(context, monster.type)}, '
                            '${alignmentLabel(context, monster.alignment)}',
                  style: textTheme.bodyMedium?.copyWith(color: muted),
                ),
                const SizedBox(height: appGap),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _Stat(label: 'CR', value: crLabel(monster.cr)),
                    _Stat(
                      label: tr(context, 'XP', 'XP'),
                      value: '${monster.xp}',
                    ),
                    _Stat(
                      label: tr(context, 'БМ', 'PB'),
                      value: signed(monster.pb),
                    ),
                    _Stat(
                      label: tr(context, 'КД', 'AC'),
                      value: '${monster.ac} (${monster.acType})',
                    ),
                    _Stat(
                      label: tr(context, 'ХП', 'HP'),
                      value: '${monster.hp} (${monster.hitDice})',
                    ),
                  ],
                ),
                const SizedBox(height: appGap),
                Text(
                  '${tr(context, 'Скорость', 'Speed')}: '
                  '${ru != null && ru.speed.isNotEmpty ? ru.speed : monster.speed.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
                ),
              ],
            ),
          ),
          const SizedBox(height: appGap),
          AppCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 6; i++)
                  Column(
                    children: [
                      Text(_abilityNames[i], style: textTheme.labelMedium),
                      Text(
                        '${monster.abilities[i]}',
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        signed(abilityModifier(monster.abilities[i])),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (ru != null && (ru.saves.isNotEmpty || ru.skills.isNotEmpty))
            _Block(
              title: tr(context, 'Спасброски и навыки', 'Saves and skills'),
              text: [ru.saves, ru.skills].where((t) => t.isNotEmpty).join('; '),
            )
          else if (monster.proficiencies.isNotEmpty)
            _Block(
              title: tr(context, 'Спасброски и навыки', 'Saves and skills'),
              text: monster.proficiencies
                  .map(
                    (p) =>
                        '${p.name.replaceFirst(RegExp(r'^(Saving Throw|Skill): '), '')} ${signed(p.value)}',
                  )
                  .join(', '),
            ),
          if (monster.resistances.isNotEmpty)
            _Block(
              title: tr(context, 'Сопротивления', 'Resistances'),
              text: monster.resistances.join(', '),
            ),
          if (monster.immunities.isNotEmpty)
            _Block(
              title: tr(context, 'Иммунитеты', 'Immunities'),
              text: monster.immunities.join(', '),
            ),
          if (monster.vulnerabilities.isNotEmpty)
            _Block(
              title: tr(context, 'Уязвимости', 'Vulnerabilities'),
              text: monster.vulnerabilities.join(', '),
            ),
          if (monster.conditionImmunities.isNotEmpty)
            _Block(
              title: tr(
                context,
                'Иммунитет к состояниям',
                'Condition immunities',
              ),
              text: monster.conditionImmunities.join(', '),
            ),
          _Block(
            title: tr(context, 'Чувства', 'Senses'),
            text: ru != null && ru.senses.isNotEmpty
                ? ru.senses
                : monster.senses.entries
                      .map((e) => '${e.key.replaceAll('_', ' ')} ${e.value}')
                      .join(', '),
          ),
          _Block(
            title: tr(context, 'Языки', 'Languages'),
            text: ru != null && ru.languages.isNotEmpty
                ? ru.languages
                : (monster.languages.isEmpty ? '—' : monster.languages),
          ),
          _EntrySection(
            title: tr(context, 'Особенности', 'Traits'),
            entries: ru != null ? ru.traits : monster.traits,
          ),
          _EntrySection(
            title: tr(context, 'Действия', 'Actions'),
            entries: ru != null ? ru.actions : monster.actions,
          ),
          if (ru != null)
            _EntrySection(
              title: tr(context, 'Реакции', 'Reactions'),
              entries: ru.reactions,
            ),
          _EntrySection(
            title: tr(context, 'Легендарные действия', 'Legendary actions'),
            entries: ru != null ? ru.legendary : monster.legendary,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(text),
        ],
      ),
    );
  }
}

class _EntrySection extends StatelessWidget {
  const _EntrySection({required this.title, required this.entries});

  final String title;
  final List<MonsterEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title: title),
        for (final entry in entries)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(entry.name),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            expandedAlignment: Alignment.centerLeft,
            children: [Text(entry.desc)],
          ),
      ],
    );
  }
}
