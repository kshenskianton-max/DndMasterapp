import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../widgets.dart';
import 'favorite_button.dart';
import '../store.dart';

const List<String> _abilityNames = ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'];
const List<String> _abilityNamesRu = ['СИЛ', 'ЛОВ', 'ТЕЛ', 'ИНТ', 'МДР', 'ХАР'];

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
    final ru = monsterRuFor(context, monster);
    final abilityLabels = ru != null ? _abilityNamesRu : _abilityNames;
    final acText = ru == null
        ? '${monster.ac} (${monster.acType})'
        : ru.acNote.isEmpty
        ? '${monster.ac}'
        : '${monster.ac} (${ru.acNote})';
    final hpText = ru == null
        ? '${monster.hp} (${monster.hitDice})'
        : '${monster.hp} (${ru.hpFormula})';
    final resistanceText = ru != null
        ? ru.resistances
        : monster.resistances.join(', ');
    final immunityText = ru != null
        ? ru.immunities
        : monster.immunities.join(', ');
    final vulnerabilityText = ru != null
        ? ru.vulnerabilities
        : monster.vulnerabilities.join(', ');
    final conditionText = ru != null
        ? ru.conditionImmunities
        : monster.conditionImmunities.join(', ');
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
                    _Stat(
                      label: tr(context, 'ПО', 'CR'),
                      value: crLabel(monster.cr),
                    ),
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
                      value: acText,
                    ),
                    _Stat(
                      label: tr(context, 'ХП', 'HP'),
                      value: hpText,
                    ),
                  ],
                ),
                const SizedBox(height: appGap),
                Text(
                  '${tr(context, 'Скорость', 'Speed')}: '
                  '${ru != null ? ru.speed : monster.speed.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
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
                      Text(abilityLabels[i], style: textTheme.labelMedium),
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
          else if (ru == null && monster.proficiencies.isNotEmpty)
            _Block(
              title: tr(context, 'Спасброски и навыки', 'Saves and skills'),
              text: monster.proficiencies
                  .map(
                    (p) =>
                        '${p.name.replaceFirst(RegExp(r'^(Saving Throw|Skill): '), '')} ${signed(p.value)}',
                  )
                  .join(', '),
            ),
          if (resistanceText.isNotEmpty)
            _Block(
              title: tr(context, 'Сопротивления', 'Resistances'),
              text: resistanceText,
            ),
          if (immunityText.isNotEmpty)
            _Block(
              title: tr(context, 'Иммунитеты', 'Immunities'),
              text: immunityText,
            ),
          if (vulnerabilityText.isNotEmpty)
            _Block(
              title: tr(context, 'Уязвимости', 'Vulnerabilities'),
              text: vulnerabilityText,
            ),
          if (conditionText.isNotEmpty)
            _Block(
              title: tr(
                context,
                'Иммунитет к состояниям',
                'Condition immunities',
              ),
              text: conditionText,
            ),
          _Block(
            title: tr(context, 'Чувства', 'Senses'),
            text: ru != null
                ? ru.senses
                : monster.senses.entries
                      .map((e) => '${e.key.replaceAll('_', ' ')} ${e.value}')
                      .join(', '),
          ),
          _Block(
            title: tr(context, 'Языки', 'Languages'),
            text: ru != null
                ? (ru.languages.isEmpty ? '—' : ru.languages)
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
