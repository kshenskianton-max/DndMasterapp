import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../engine.dart';
import '../items.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Таблица случайных событий: пары русского и английского текста.
const List<(String, String)> randomEvents = [
  (
    'Гонец принёс срочное письмо с печатью неизвестного ордена.',
    'A messenger brings an urgent letter sealed with an unknown order\'s seal.',
  ),
  (
    'Ночью в лагере пропала провизия, а следов нет.',
    'Overnight, supplies vanish from camp and there are no tracks.',
  ),
  (
    'Путники встречают торговца, который продаёт карту «без обмана».',
    'The party meets a merchant selling a map "no tricks, honest".',
  ),
  (
    'Пошёл сильный дождь, дорога размыта, тележка застряла.',
    'Heavy rain turns the road to mud and a cart gets stuck.',
  ),
  (
    'Из реки выловили бутылку с запиской на забытом языке.',
    'A bottle with a note in a forgotten language is pulled from the river.',
  ),
  (
    'Городская стража ищет похожих на героев людей.',
    'City guards are looking for people who look like the heroes.',
  ),
  (
    'Выводок диких животных перебегает дорогу и пугает лошадей.',
    'A pack of wild animals crosses the road and spooks the horses.',
  ),
  (
    'Местный жрец просит помочь с ритуалом у старого алтаря.',
    'A local priest asks for help with a ritual at an old altar.',
  ),
  (
    'Сигнальный дым поднимается над соседним холмом.',
    'Signal smoke rises from a hill nearby.',
  ),
  (
    'Найдена свежая могила без надписи.',
    'A fresh grave with no inscription is found.',
  ),
  (
    'Заблудившийся ребёнок говорит, что его ведёт «добрая тень».',
    'A lost child says a "kind shadow" is leading them.',
  ),
  (
    'Погода резко меняется: туман скрывает тропу.',
    'The weather turns sharply and fog hides the trail.',
  ),
  (
    'Бард просит рассказать историю в обмен на ночлег и еду.',
    'A bard asks for a story in exchange for a bed and a meal.',
  ),
  (
    'Вдалеке слышен рёв, похожий на зов крупного зверя.',
    'A roar, like the call of a large beast, echoes in the distance.',
  ),
  (
    'Караван просит охрану до следующего поселения.',
    'A caravan asks for escort to the next settlement.',
  ),
  (
    'На стене таверны появилась свежая надпись с угрозой.',
    'A fresh threatening message appears on the tavern wall.',
  ),
];

String _logKindLabel(BuildContext context, LogKind kind) => switch (kind) {
  LogKind.event => tr(context, 'Событие', 'Event'),
  LogKind.encounter => tr(context, 'Бой', 'Encounter'),
  LogKind.loot => tr(context, 'Добыча', 'Loot'),
  LogKind.quest => tr(context, 'Квест', 'Quest'),
  LogKind.xp => tr(context, 'Опыт', 'XP'),
};

String _difficultyLabel(BuildContext context, EncounterDifficulty d) =>
    switch (d) {
      EncounterDifficulty.easy => tr(context, 'Лёгкая', 'Easy'),
      EncounterDifficulty.medium => tr(context, 'Средняя', 'Medium'),
      EncounterDifficulty.hard => tr(context, 'Трудная', 'Hard'),
      EncounterDifficulty.deadly => tr(context, 'Смертельная', 'Deadly'),
    };

String _crText(double cr) {
  if (cr == 0.125) return '1/8';
  if (cr == 0.25) return '1/4';
  if (cr == 0.5) return '1/2';
  return cr.toStringAsFixed(0);
}

List<int> _partyLevels(Campaign campaign) => [
  for (final ch in campaign.characters) ch.level,
];

/// Экран генераторов: события, бои и добыча для Мастера.
class GeneratorsPage extends StatefulWidget {
  const GeneratorsPage({super.key, required this.store});

  final AppStore store;

  @override
  State<GeneratorsPage> createState() => _GeneratorsPageState();
}

class _GeneratorsPageState extends State<GeneratorsPage> {
  final _random = math.Random();
  (String, String)? _event;

  EncounterDifficulty _difficulty = EncounterDifficulty.medium;
  GeneratedEncounter? _encounter;
  bool _encounterEmpty = false;

  LootRoll? _loot;
  List<SrdItem>? _magicCache;

  Campaign? get _campaign => widget.store.activeCampaign;

  void _rollEvent() {
    setState(() {
      _event = randomEvents[_random.nextInt(randomEvents.length)];
    });
  }

  Future<void> _rollEncounter() async {
    final campaign = _campaign;
    if (campaign == null) return;
    final monsters = await loadBestiary(rootBundle);
    if (!mounted) return;
    final levels = _partyLevels(campaign);
    final result = generateEncounter(
      pool: monsters,
      levels: levels,
      difficulty: _difficulty,
      random: _random,
    );
    setState(() {
      _monstersById = {for (final m in monsters) m.id: m};
      _encounter = result;
      _encounterEmpty = result == null;
    });
  }

  Future<void> _rollLoot() async {
    final campaign = _campaign;
    if (campaign == null) return;
    _magicCache ??= [
      for (final item in await loadItems(rootBundle))
        if (item.isMagic) item,
    ];
    if (!mounted) return;
    setState(() {
      _loot = rollLoot(
        tier: lootTierFor(_partyLevels(campaign)),
        magicItems: _magicCache!,
        random: _random,
      );
    });
  }

  String _encounterSummary(BuildContext context, GeneratedEncounter e) {
    final monsters = _monstersById;
    return [
      for (final entry in e.entries)
        if (monsters[entry.monsterId] != null)
          '${entry.count} × ${monsterName(context, monsters[entry.monsterId]!)}'
              ' (CR ${_crText(monsters[entry.monsterId]!.cr)})',
    ].join('\n');
  }

  Map<String, Monster> _monstersById = const {};

  Future<void> _ensureMonsters() async {
    if (_monstersById.isNotEmpty) return;
    final list = await loadBestiary(rootBundle);
    if (!mounted) return;
    setState(() => _monstersById = {for (final m in list) m.id: m});
  }

  @override
  void initState() {
    super.initState();
    _ensureMonsters();
  }

  @override
  Widget build(BuildContext context) {
    final campaign = _campaign;
    final levels = campaign == null ? const <int>[] : _partyLevels(campaign);
    final enc = _encounter;
    final loot = _loot;
    final event = _event;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Генераторы', 'Generators'))),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          if (levels.isEmpty)
            HintText(
              tr(
                context,
                'Добавьте персонажей: уровни группы нужны для боя и добычи.',
                'Add characters: the party levels are needed for encounters and loot.',
              ),
            ),
          SectionTitle(title: tr(context, 'Случайное событие', 'Random event')),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (event != null)
                  Text(tr(context, event.$1, event.$2))
                else
                  HintText(
                    tr(context, 'Нажмите, чтобы бросить', 'Tap to roll'),
                  ),
                const SizedBox(height: appGap),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _rollEvent,
                      icon: const Icon(Icons.casino_outlined),
                      label: Text(tr(context, 'Бросить', 'Roll')),
                    ),
                    const SizedBox(width: appGap),
                    if (event != null && campaign != null)
                      TextButton(
                        onPressed: () => widget.store.addLogEntry(
                          LogKind.event,
                          tr(context, event.$1, event.$2),
                        ),
                        child: Text(tr(context, 'В журнал', 'To log')),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SectionTitle(
            title: tr(context, 'Генератор боя', 'Encounter generator'),
          ),
          SegmentedButton<EncounterDifficulty>(
            segments: [
              for (final d in EncounterDifficulty.values)
                ButtonSegment<EncounterDifficulty>(
                  value: d,
                  label: Text(_difficultyLabel(context, d)),
                ),
            ],
            selected: {_difficulty},
            onSelectionChanged: (s) => setState(() => _difficulty = s.first),
          ),
          const SizedBox(height: appGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (enc != null) ...[
                  Text(_encounterSummary(context, enc)),
                  const SizedBox(height: 4),
                  HintText(
                    tr(
                      context,
                      'Опыт: ${enc.rawXp}, с множителем: ${enc.adjustedXp.round()}',
                      'XP: ${enc.rawXp}, adjusted: ${enc.adjustedXp.round()}',
                    ),
                  ),
                ] else if (_encounterEmpty)
                  HintText(
                    tr(
                      context,
                      'Подходящую встречу подобрать не удалось',
                      'No suitable encounter found',
                    ),
                  )
                else
                  HintText(
                    tr(context, 'Встреча не создана', 'No encounter yet'),
                  ),
                const SizedBox(height: appGap),
                Wrap(
                  spacing: appGap,
                  children: [
                    OutlinedButton.icon(
                      onPressed: levels.isEmpty ? null : _rollEncounter,
                      icon: const Icon(Icons.shuffle),
                      label: Text(tr(context, 'Сгенерировать', 'Generate')),
                    ),
                    if (enc != null && campaign != null) ...[
                      TextButton(
                        onPressed: () => widget.store.addLogEntry(
                          LogKind.encounter,
                          _encounterSummary(context, enc),
                        ),
                        child: Text(tr(context, 'В журнал', 'To log')),
                      ),
                      TextButton(
                        onPressed: () => _saveTemplate(context, enc),
                        child: Text(tr(context, 'В заготовки', 'To templates')),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          SectionTitle(
            title: tr(context, 'Генератор добычи', 'Loot generator'),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (loot != null) ...[
                  Text(
                    tr(
                      context,
                      'Золото: ${loot.gold} зм',
                      'Gold: ${loot.gold} gp',
                    ),
                  ),
                  for (final item in loot.items) Text('• $item'),
                  if (loot.items.isEmpty)
                    HintText(
                      tr(context, 'Магических предметов нет', 'No magic items'),
                    ),
                ] else
                  HintText(tr(context, 'Добыча не создана', 'No loot yet')),
                const SizedBox(height: appGap),
                Wrap(
                  spacing: appGap,
                  children: [
                    OutlinedButton.icon(
                      onPressed: levels.isEmpty ? null : _rollLoot,
                      icon: const Icon(Icons.diamond_outlined),
                      label: Text(tr(context, 'Бросить добычу', 'Roll loot')),
                    ),
                    if (loot != null && campaign != null)
                      TextButton(
                        onPressed: () {
                          widget.store.addToTreasury(
                            gold: loot.gold,
                            items: loot.items,
                          );
                          widget.store.addLogEntry(
                            LogKind.loot,
                            ['${loot.gold} зм', ...loot.items].join(', '),
                          );
                          setState(() => _loot = null);
                        },
                        child: Text(tr(context, 'В казну', 'To treasury')),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveTemplate(BuildContext context, GeneratedEncounter e) async {
    final name = await promptText(
      context,
      title: tr(context, 'Название заготовки', 'Template name'),
      label: tr(context, 'Название', 'Name'),
      initial: tr(context, 'Случайная встреча', 'Random encounter'),
    );
    if (name == null || name.isEmpty) return;
    widget.store.saveTemplate(
      EncounterTemplate(id: newId(), name: name, entries: e.entries),
    );
  }
}

/// Журнал кампании и казна группы.
class CampaignLogPage extends StatelessWidget {
  const CampaignLogPage({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final campaign = store.activeCampaign;
    if (campaign == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr(context, 'Журнал', 'Log'))),
        body: const Center(child: Text('—')),
      );
    }
    final entries = campaign.log.reversed.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Журнал и казна', 'Log and treasury')),
        actions: [
          IconButton(
            tooltip: tr(context, 'Добавить запись', 'Add entry'),
            icon: const Icon(Icons.add),
            onPressed: () async {
              final text = await promptText(
                context,
                title: tr(context, 'Запись в журнал', 'Log entry'),
                label: tr(context, 'Текст', 'Text'),
                multiline: true,
              );
              if (text == null || text.isEmpty) return;
              store.addLogEntry(LogKind.event, text);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          SectionTitle(title: tr(context, 'Казна', 'Treasury')),
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr(
                      context,
                      'Золото: ${campaign.gold} зм',
                      'Gold: ${campaign.gold} gp',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: campaign.gold <= 0
                      ? null
                      : () async {
                          final text = await promptText(
                            context,
                            title: tr(
                              context,
                              'Потратить золото',
                              'Spend gold',
                            ),
                            label: tr(context, 'Сумма', 'Amount'),
                          );
                          final amount = int.tryParse(text ?? '');
                          if (amount == null || amount <= 0) return;
                          store.spendGold(amount);
                        },
                  child: Text(tr(context, 'Потратить', 'Spend')),
                ),
              ],
            ),
          ),
          if (campaign.loot.isEmpty)
            HintText(
              tr(context, 'Предметов в казне нет', 'No items in treasury'),
            ),
          for (var i = 0; i < campaign.loot.length; i++)
            AppCard(
              child: Row(
                children: [
                  Expanded(child: Text(campaign.loot[i])),
                  IconButton(
                    tooltip: tr(
                      context,
                      'Убрать из казны',
                      'Remove from treasury',
                    ),
                    icon: const Icon(Icons.close),
                    onPressed: () => store.removeLoot(i),
                  ),
                ],
              ),
            ),
          SectionTitle(title: tr(context, 'История', 'History')),
          if (entries.isEmpty)
            HintText(tr(context, 'Записей пока нет', 'No entries yet')),
          for (final entry in entries)
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HintText(
                          '${_logKindLabel(context, entry.kind)} · '
                          '${formatDateTime(entry.at)}',
                        ),
                        Text(entry.text),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Удалить', 'Delete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => store.deleteLogEntry(entry.id),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
