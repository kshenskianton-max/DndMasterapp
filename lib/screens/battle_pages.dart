import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../engine.dart';
import '../image_picker_util.dart';
import '../image_store.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'encounter_pages.dart';

final _random = math.Random();

/// Короткое имя для фишки: первые буквы первых двух слов.
String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  final letters = [
    for (final p in parts)
      if (p.isNotEmpty) p.substring(0, 1).toUpperCase(),
  ];
  if (letters.isEmpty) return '?';
  return letters.take(2).join();
}

/// Расстояние по правилам 5e: диагональ считается как прямой шаг.
int cellDistance(int x1, int y1, int x2, int y2) =>
    math.max((x1 - x2).abs(), (y1 - y2).abs());

Future<int?> _promptInt(
  BuildContext context, {
  required String title,
  String initial = '',
}) async {
  final text = await promptText(
    context,
    title: title,
    label: tr(context, 'Число', 'Number'),
    initial: initial,
  );
  return int.tryParse((text ?? '').trim());
}

/// Вкладка «Энкаунтеры»: активный набор существ и инициатива.
class EncountersTab extends StatelessWidget {
  const EncountersTab({super.key, required this.store, this.embedded = false});

  final AppStore store;

  /// Внутри вкладки «Бой»: без своей строки заголовка.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final campaign = store.activeCampaign;
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(title: Text(tr(context, 'Энкаунтеры', 'Encounters'))),
      body: campaign == null
          ? EmptyState(
              icon: Icons.casino_outlined,
              message: tr(
                context,
                'Сначала создайте кампанию',
                'Create a campaign first',
              ),
            )
          : _EncounterBody(store: store, campaign: campaign),
    );
  }
}

class _EncounterBody extends StatelessWidget {
  const _EncounterBody({required this.store, required this.campaign});

  final AppStore store;
  final Campaign campaign;

  BattleState get battle => campaign.battle;

  Future<void> _addMonster(BuildContext context) async {
    final monster = await Navigator.of(context).push<Monster>(
      MaterialPageRoute<Monster>(builder: (_) => const MonsterPickerPage()),
    );
    if (monster == null || !context.mounted) return;
    final count = await _promptInt(
      context,
      title: tr(context, 'Сколько существ?', 'How many creatures?'),
      initial: '1',
    );
    if (count == null || count < 1 || count > 20) return;
    if (!context.mounted) return;
    final base = monsterName(context, monster);
    final existing = battle.combatants
        .where((c) => c.monsterId == monster.id)
        .length;
    final mod = abilityModifier(monster.abilities[1]);
    for (var i = 0; i < count; i++) {
      final number = existing + i + 1;
      store.addCombatant(
        Combatant(
          id: newId(),
          name: count == 1 && existing == 0 ? base : '$base $number',
          monsterId: monster.id,
          maxHp: monster.hp,
          hp: monster.hp,
          initMod: mod,
        ),
      );
    }
  }

  Future<void> _addCharacter(BuildContext context) async {
    if (campaign.characters.isEmpty) return;
    final character = await showDialog<Character>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr(ctx, 'Персонаж', 'Character')),
        children: [
          for (final ch in campaign.characters)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(ch),
              child: Text(ch.name),
            ),
        ],
      ),
    );
    if (character == null || !context.mounted) return;
    final hp = await _promptInt(
      context,
      title: tr(context, 'Максимум HP', 'Max HP'),
      initial: '10',
    );
    if (hp == null || hp < 1) return;
    store.addCombatant(
      Combatant(
        id: newId(),
        name: character.name,
        isPlayer: true,
        maxHp: hp,
        hp: hp,
      ),
    );
  }

  void _start() {
    if (battle.combatants.any((c) => c.initiative == null)) {
      store.rollAllInitiative(_random);
    }
    store.startBattle();
  }

  Future<void> _damage(BuildContext context, Combatant c) async {
    final n = await _promptInt(
      context,
      title: tr(context, 'Урон: ${c.name}', 'Damage: ${c.name}'),
    );
    if (n == null || n <= 0) return;
    store.setHp(c.id, c.hp - n);
  }

  Future<void> _heal(BuildContext context, Combatant c) async {
    final n = await _promptInt(
      context,
      title: tr(context, 'Лечение: ${c.name}', 'Heal: ${c.name}'),
    );
    if (n == null || n <= 0) return;
    store.setHp(c.id, c.hp + n);
  }

  Future<void> _initiative(BuildContext context, Combatant c) async {
    final value = await _promptInt(
      context,
      title: tr(context, 'Инициатива: ${c.name}', 'Initiative: ${c.name}'),
      initial: c.initiative?.toString() ?? '',
    );
    if (value == null) return;
    store.setInitiative(c.id, value);
  }

  Future<void> _remove(BuildContext context, Combatant c) async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Убрать участника?', 'Remove combatant?'),
      message: c.name,
      confirmLabel: tr(context, 'Убрать', 'Remove'),
    );
    if (ok) store.removeCombatant(c.id);
  }

  @override
  Widget build(BuildContext context) {
    final order = initiativeOrder(battle.combatants);
    final current = battle.currentId;
    String? currentName;
    for (final c in battle.combatants) {
      if (c.id == current) currentName = c.name;
    }
    return ListView(
      padding: const EdgeInsets.all(appGap),
      children: [
        AppCard(
          child: battle.started
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        context,
                        'Раунд ${battle.round} · ${battle.combatants.length} участников',
                        'Round ${battle.round} · ${battle.combatants.length} combatants',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      tr(
                        context,
                        'Ход ${order.indexWhere((c) => c.id == current) + 1} из ${order.length}${currentName == null ? '' : ': $currentName'}',
                        'Turn ${order.indexWhere((c) => c.id == current) + 1} of ${order.length}${currentName == null ? '' : ': $currentName'}',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: appGap),
                    Wrap(
                      spacing: appGap,
                      children: [
                        FilledButton(
                          onPressed: () => store.nextBattleTurn(),
                          child: Text(
                            tr(context, 'Следующий ход', 'Next turn'),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => store.endBattle(),
                          child: Text(
                            tr(context, 'Завершить бой', 'End battle'),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(context, 'Бой не начат', 'Battle not started')),
                    const SizedBox(height: appGap),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: battle.combatants.isEmpty ? null : _start,
                      child: Text(tr(context, 'Начать бой', 'Start battle')),
                    ),
                    if (battle.combatants.isEmpty)
                      HintText(
                        tr(context, 'добавьте участников', 'add combatants'),
                      ),
                  ],
                ),
        ),
        Wrap(
          spacing: appGap,
          runSpacing: appGap,
          children: [
            OutlinedButton.icon(
              onPressed: () => _addMonster(context),
              icon: const Icon(Icons.pets_outlined),
              label: Text(tr(context, 'Существо', 'Creature')),
            ),
            OutlinedButton.icon(
              onPressed: campaign.characters.isEmpty
                  ? null
                  : () => _addCharacter(context),
              icon: const Icon(Icons.person_outline),
              label: Text(tr(context, 'Персонаж', 'Character')),
            ),
            OutlinedButton.icon(
              onPressed: battle.combatants.isEmpty
                  ? null
                  : () => store.rollAllInitiative(_random),
              icon: const Icon(Icons.casino_outlined),
              label: Text(tr(context, 'Инициатива', 'Initiative')),
            ),
            if (battle.combatants.isNotEmpty)
              TextButton(
                onPressed: () => store.clearBattle(),
                child: Text(tr(context, 'Очистить', 'Clear')),
              ),
          ],
        ),
        if (battle.sourceTitle != null)
          HintText(
            tr(
              context,
              'Из блока «${battle.sourceTitle}»',
              'From block «${battle.sourceTitle}»',
            ),
          ),
        SectionTitle(title: tr(context, 'Участники', 'Participants')),
        if (order.isEmpty)
          HintText(
            tr(context, 'Сначала добавьте участников', 'Add combatants first'),
          ),
        for (final c in order)
          AppCard(
            child: Row(
              children: [
                InkWell(
                  onTap: () => _initiative(context, c),
                  child: CircleAvatar(
                    radius: 16,
                    child: Text(c.initiative?.toString() ?? '—'),
                  ),
                ),
                const SizedBox(width: appGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: TextStyle(
                          fontWeight: c.id == current
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      InkWell(
                        onTap: () async {
                          final hp = await _promptInt(
                            context,
                            title: tr(
                              context,
                              'HP: ${c.name}',
                              'HP: ${c.name}',
                            ),
                            initial: '${c.hp}',
                          );
                          if (hp == null) return;
                          store.setHp(c.id, hp);
                        },
                        child: Text(
                          'HP ${c.hp} / ${c.maxHp}'
                          '${c.onField ? ' · ${tr(context, 'на поле', 'on field')}' : ''}',
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr(context, 'Урон', 'Damage'),
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => _damage(context, c),
                ),
                IconButton(
                  tooltip: tr(context, 'Лечение', 'Heal'),
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _heal(context, c),
                ),
                IconButton(
                  tooltip: tr(context, 'Убрать', 'Remove'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _remove(context, c),
                ),
              ],
            ),
          ),
        if (battle.log.isNotEmpty) ...[
          SectionTitle(title: tr(context, 'Лог', 'Log')),
          for (final line in battle.log) HintText(line),
        ],
      ],
    );
  }
}

/// Вкладка «Поле боя»: сетка, фишки участников и расстояния.
class BattlefieldTab extends StatefulWidget {
  const BattlefieldTab({super.key, required this.store, this.embedded = false});

  final AppStore store;

  /// Внутри вкладки «Бой»: инструменты выводятся строкой над полем.
  final bool embedded;

  @override
  State<BattlefieldTab> createState() => _BattlefieldTabState();
}

class _BattlefieldTabState extends State<BattlefieldTab> {
  String? _selected;

  static const double _cell = 44;

  /// Форма и размер поля: квадрат, 3:2 или вытянутое 1:2; размер — длинная сторона.
  Future<void> _setupGrid(BuildContext context, BattleState battle) async {
    var shape = 0;
    var size = 16;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) {
          final scheme = Theme.of(context).colorScheme;
          final cols = shape == 2 ? (size / 2).round() : size;
          final rows = switch (shape) {
            1 => (size * 2 / 3).round(),
            _ => size,
          };
          final tiles = [
            (tr(context, 'Квадрат', 'Square'), 36.0, 36.0),
            (tr(context, 'Прямоугольник', 'Rectangle'), 42.0, 28.0),
            (tr(context, 'Вытянутое', 'Tall'), 24.0, 48.0),
          ];
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(appGap, 0, appGap, appGap),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < tiles.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 96),
                              backgroundColor: shape == i
                                  ? scheme.surfaceContainerHighest
                                  : null,
                            ),
                            onPressed: () => setSheet(() => shape = i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: tiles[i].$2,
                                  height: tiles[i].$3,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: scheme.onSurface,
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tiles[i].$1,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: appGap),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment<int>(
                        value: 10,
                        label: Text(tr(context, 'Мелкий 10', 'Small 10')),
                      ),
                      ButtonSegment<int>(
                        value: 16,
                        label: Text(tr(context, 'Средний 16', 'Medium 16')),
                      ),
                      ButtonSegment<int>(
                        value: 24,
                        label: Text(tr(context, 'Большой 24', 'Large 24')),
                      ),
                    ],
                    selected: {size},
                    onSelectionChanged: (s) => setSheet(() => size = s.first),
                  ),
                  const SizedBox(height: appGap),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: () {
                      widget.store.setBattleGrid(cols: cols, rows: rows);
                      Navigator.of(sheetContext).pop();
                    },
                    child: Text(
                      tr(
                        context,
                        'Создать поле · $cols × $rows',
                        'Create grid · $cols × $rows',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _onCellTap(BuildContext context, BattleState battle, int x, int y) {
    final occupant = battle.combatants
        .where((c) => c.onField && c.x == x && c.y == y)
        .firstOrNull;
    if (occupant != null) {
      setState(() => _selected = occupant.id);
      return;
    }
    final selectedId = _selected;
    if (selectedId == null) return;
    Combatant? mover;
    for (final c in battle.combatants) {
      if (c.id == selectedId) mover = c;
    }
    if (mover == null) return;
    final from = mover.onField
        ? cellDistance(mover.x!, mover.y!, x, y) * battle.cellFeet
        : null;
    widget.store.placeCombatant(selectedId, x, y);
    if (from != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              tr(context, 'Перемещение: $from фт', 'Moved: $from ft'),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => _build(context),
    );
  }

  List<Widget> _toolbar(BuildContext context, BattleState battle) {
    return [
      IconButton(
        tooltip: tr(context, 'Размер поля', 'Grid size'),
        icon: const Icon(Icons.aspect_ratio),
        onPressed: () => _setupGrid(context, battle),
      ),
      IconButton(
        tooltip: tr(context, 'Фон поля', 'Field background'),
        icon: const Icon(Icons.image_outlined),
        onPressed: () => editImage(
          context,
          current: battle.backgroundRef,
          apply: widget.store.setBattleBackground,
        ),
      ),
    ];
  }

  Widget _build(BuildContext context) {
    final campaign = widget.store.activeCampaign;
    final scheme = Theme.of(context).colorScheme;
    if (campaign == null) {
      return Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(title: Text(tr(context, 'Поле боя', 'Battlefield'))),
        body: EmptyState(
          icon: Icons.grid_on,
          message: tr(
            context,
            'Сначала создайте кампанию',
            'Create a campaign first',
          ),
        ),
      );
    }
    final battle = campaign.battle;
    final tokens = {
      for (final c in battle.combatants)
        if (c.onField) '${c.x},${c.y}': c,
    };
    Combatant? selected;
    for (final c in battle.combatants) {
      if (c.id == _selected) selected = c;
    }
    if (selected == null) _selected = null;
    final selectedNow = selected;

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(tr(context, 'Поле боя', 'Battlefield')),
              actions: _toolbar(context, battle),
            ),
      body: Column(
        children: [
          if (widget.embedded) Row(children: _toolbar(context, battle)),
          Padding(
            padding: const EdgeInsets.fromLTRB(appGap, appGap, appGap, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (battle.combatants.isEmpty)
                  HintText(
                    tr(
                      context,
                      'Сначала добавьте участников на вкладке «Энкаунтеры»',
                      'Add combatants on the Encounters tab first',
                    ),
                  ),
                for (final c in battle.combatants)
                  ChoiceChip(
                    label: Text(c.onField ? c.name : '${c.name} ·'),
                    selected: _selected == c.id,
                    onSelected: (_) => setState(
                      () => _selected = _selected == c.id ? null : c.id,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: appGap,
              vertical: 4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: HintText(
                    tr(
                      context,
                      'Поле ${battle.cols}×${battle.rows}, клетка ${battle.cellFeet} фт'
                          '${selected == null ? '' : '. Выбран: ${selected.name}, тап по клетке — переместить'}',
                      'Grid ${battle.cols}×${battle.rows}, cell ${battle.cellFeet} ft'
                          '${selected == null ? '' : '. Selected: ${selected.name}, tap a cell to move'}',
                    ),
                  ),
                ),
                if (selectedNow != null && selectedNow.onField)
                  TextButton(
                    onPressed: () =>
                        widget.store.placeCombatant(selectedNow.id, null, null),
                    child: Text(tr(context, 'Снять', 'Remove')),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.contain,
              child: Padding(
                padding: const EdgeInsets.all(appGap),
                child: Stack(
                  children: [
                    if (battle.backgroundRef != null)
                      Positioned.fill(
                        child: ImageStore.view(
                          battle.backgroundRef!,
                          fit: BoxFit.fill,
                        ),
                      ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var y = 0; y < battle.rows; y++)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var x = 0; x < battle.cols; x++)
                                _cellWidget(
                                  context,
                                  battle,
                                  tokens['$x,$y'],
                                  x,
                                  y,
                                  scheme,
                                ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cellWidget(
    BuildContext context,
    BattleState battle,
    Combatant? token,
    int x,
    int y,
    ColorScheme scheme,
  ) {
    final dotOnly = battle.cols >= 24 || battle.rows >= 24;
    final isCurrent = token != null && token.id == battle.currentId;
    final isSelected = token != null && token.id == _selected;
    return GestureDetector(
      onTap: () => _onCellTap(context, battle, x, y),
      child: Container(
        width: _BattlefieldTabState._cell,
        height: _BattlefieldTabState._cell,
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant, width: 0.5),
        ),
        alignment: Alignment.center,
        child: token == null
            ? null
            : Container(
                width: dotOnly ? 8 : _BattlefieldTabState._cell - 6,
                height: dotOnly ? 8 : _BattlefieldTabState._cell - 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: token.isPlayer ? scheme.primary : scheme.error,
                  border: Border.all(
                    color: isSelected
                        ? scheme.tertiary
                        : (isCurrent ? scheme.secondary : Colors.transparent),
                    width: 3,
                  ),
                ),
                alignment: Alignment.center,
                child: dotOnly
                    ? null
                    : Text(
                        _initials(token.name),
                        style: TextStyle(
                          color: token.isPlayer
                              ? scheme.onPrimary
                              : scheme.onError,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
              ),
      ),
    );
  }
}
