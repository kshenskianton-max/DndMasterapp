import 'dart:math' show max;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../items.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'item_picker.dart';

/// Квесты: группы по статусу, карточка с этапами и наградами.
class QuestsPage extends StatelessWidget {
  const QuestsPage({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final campaign = store.activeCampaign;
        final quests = sortQuests(campaign?.quests ?? const <Quest>[]);
        final currentId = quests
            .where((q) => q.status == QuestStatus.active)
            .firstOrNull
            ?.id;
        final groups = [
          (QuestStatus.active, tr(context, 'ТЕКУЩИЕ', 'CURRENT')),
          (QuestStatus.completed, tr(context, 'ВЫПОЛНЕННЫЕ', 'COMPLETED')),
          (QuestStatus.failed, tr(context, 'ПРОВАЛЕННЫЕ', 'FAILED')),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Квесты', 'Quests')),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(22),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  tr(
                    context,
                    'Активных ${quests.where((q) => q.status == QuestStatus.active).length} из ${quests.length}',
                    'Active ${quests.where((q) => q.status == QuestStatus.active).length} of ${quests.length}',
                  ),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(tr(context, '+ Квест', '+ Quest')),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuestEditPage(store: store),
              ),
            ),
          ),
          body: quests.isEmpty
              ? EmptyState(
                  icon: Icons.flag_outlined,
                  message: tr(context, 'Квестов пока нет', 'No quests yet'),
                )
              : ListView(
                  padding: const EdgeInsets.all(appGap),
                  children: [
                    SegmentedButton<LevelMode>(
                      segments: [
                        ButtonSegment<LevelMode>(
                          value: LevelMode.milestone,
                          label: Text(
                            levelModeLabel(context, LevelMode.milestone),
                          ),
                        ),
                        ButtonSegment<LevelMode>(
                          value: LevelMode.xp,
                          label: Text(levelModeLabel(context, LevelMode.xp)),
                        ),
                      ],
                      selected: {campaign?.levelMode ?? LevelMode.xp},
                      onSelectionChanged: (selection) =>
                          store.setLevelMode(selection.first),
                    ),
                    const SizedBox(height: appGap),
                    for (final (status, label) in groups)
                      if (quests.any((q) => q.status == status)) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 8),
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        for (final quest in quests)
                          if (quest.status == status)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _QuestCard(
                                store: store,
                                quest: quest,
                                current: quest.id == currentId,
                              ),
                            ),
                      ],
                  ],
                ),
        );
      },
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.store,
    required this.quest,
    required this.current,
  });

  final AppStore store;
  final Quest quest;
  final bool current;

  void _complete(BuildContext context) {
    final updated = quest.copyWith(status: QuestStatus.completed);
    store.saveQuest(updated);
    store.grantQuestRewards(updated, questTitle: updated.title);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(
            tr(
              context,
              'Опыт начислен группе: ${quest.rewardXp}',
              'XP given to the party: ${quest.rewardXp}',
            ),
          ),
          action: SnackBarAction(
            label: tr(context, 'Отменить', 'Undo'),
            onPressed: () {
              final error = store.revertQuestRewards(updated);
              if (error != null) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(error)));
                return;
              }
              store.saveQuest(quest);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final total = quest.steps.length;
    final done = quest.steps.where((s) => s.done).length;
    final rewards = [
      if (quest.rewardXp > 0)
        tr(context, '+${quest.rewardXp} опыта группе', '+${quest.rewardXp} XP'),
      if (quest.rewardGold > 0)
        tr(context, '${quest.rewardGold} зм в казну', '${quest.rewardGold} gp'),
      if (quest.rewardItems.isNotEmpty)
        tr(
          context,
          '${quest.rewardItems.length} предмет',
          '${quest.rewardItems.length} item',
        ),
    ];
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestEditPage(store: store, quest: quest),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(quest.title, style: textTheme.titleSmall)),
              if (current)
                Text(
                  tr(context, 'ТЕКУЩИЙ', 'CURRENT'),
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.secondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            questKindLabel(context, quest.kind),
            style: textTheme.labelSmall,
          ),
          if (quest.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              quest.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
          ],
          if (total > 0) ...[
            const SizedBox(height: 8),
            Text(
              tr(context, 'Этап $done из $total', 'Step $done of $total'),
              style: textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: done / total),
          ],
          if (rewards.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final r in rewards) Chip(label: Text(r))],
            ),
          ],
          if (quest.steps.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final step in quest.steps)
              _StepRow(
                store: store,
                quest: quest,
                step: step,
                enabled: quest.status == QuestStatus.active,
              ),
          ],
          if (quest.status == QuestStatus.active && !quest.rewardsGranted) ...[
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => _complete(context),
              child: Text(
                quest.rewardXp > 0
                    ? tr(
                        context,
                        'Выполнен · +${quest.rewardXp} опыта группе',
                        'Completed · +${quest.rewardXp} XP',
                      )
                    : tr(context, 'Выполнен', 'Completed'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Этап в карточке квеста: отметка «Выполнить» начисляет опыт этапа.
class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.store,
    required this.quest,
    required this.step,
    required this.enabled,
  });

  final AppStore store;
  final Quest quest;
  final QuestStep step;
  final bool enabled;

  void _toggle(BuildContext context) {
    final nowDone = !step.done;
    store.setStepDone(quest.id, step.id, nowDone);
    if (!nowDone) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text(
          step.rewardXp > 0
              ? tr(
                  context,
                  'Этап выполнен · +${step.rewardXp} опыта',
                  'Step done · +${step.rewardXp} XP',
                )
              : tr(context, 'Этап выполнен', 'Step done'),
        ),
        action: SnackBarAction(
          label: tr(context, 'Отменить', 'Undo'),
          onPressed: () => store.setStepDone(quest.id, step.id, false),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: step.done ? scheme.surfaceContainerHighest : null,
            child: step.done
                ? const Icon(Icons.check, size: 14)
                : Text('•', style: textTheme.labelSmall),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    decoration: step.done
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                if (step.rewardXp > 0)
                  Text(
                    tr(
                      context,
                      '+${step.rewardXp} опыта',
                      '+${step.rewardXp} XP',
                    ),
                    style: textTheme.labelSmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            onPressed: enabled ? () => _toggle(context) : null,
            child: Text(
              step.done
                  ? tr(context, 'Выполнен', 'Done')
                  : tr(context, 'Выполнить', 'Complete'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Создание и редактирование квеста: этапы, статус, история.
class QuestEditPage extends StatefulWidget {
  const QuestEditPage({super.key, required this.store, this.quest});

  final AppStore store;
  final Quest? quest;

  @override
  State<QuestEditPage> createState() => _QuestEditPageState();
}

class _QuestEditPageState extends State<QuestEditPage> {
  late final TextEditingController _title = TextEditingController(
    text: widget.quest?.title ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.quest?.description ?? '',
  );
  late final TextEditingController _location = TextEditingController(
    text: widget.quest?.location ?? '',
  );
  late QuestKind _kind = widget.quest?.kind ?? QuestKind.main;
  late QuestStatus _status = widget.quest?.status ?? QuestStatus.active;
  late bool _splitEqual = widget.quest?.splitEqual ?? true;
  late List<QuestStep> _steps = [...?widget.quest?.steps];
  late final TextEditingController _rewardXp = TextEditingController(
    text: '${widget.quest?.rewardXp ?? 0}',
  );
  late final TextEditingController _rewardGold = TextEditingController(
    text: '${widget.quest?.rewardGold ?? 0}',
  );
  // Предметы награды: ключ — id каталога (или старое название), значение — количество.
  late final Map<String, int> _items = _countRefs(
    widget.quest?.rewardItems ?? const <String>[],
  );
  late final Future<List<SrdItem>> _catalog = loadItems(rootBundle);
  List<SrdItem> _catalogList = const [];
  Map<String, SrdItem> _byKey = const {};

  static Map<String, int> _countRefs(List<String> refs) {
    final counts = <String, int>{};
    for (final ref in refs) {
      counts[ref] = (counts[ref] ?? 0) + 1;
    }
    return counts;
  }

  @override
  void initState() {
    super.initState();
    _catalog.then((items) {
      if (!mounted) return;
      setState(() {
        _catalogList = items;
        _byKey = {
          for (final item in items) ...{item.id: item, item.name: item},
        };
      });
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _rewardXp.dispose();
    _rewardGold.dispose();
    super.dispose();
  }

  Future<void> _addStep() async {
    final text = await promptText(
      context,
      title: tr(context, 'Новый этап', 'New step'),
      label: tr(context, 'Описание этапа', 'Step description'),
    );
    if (text == null || text.isEmpty) return;
    setState(() {
      _steps = [..._steps, QuestStep(id: newId(), title: text)];
    });
  }

  Future<void> _editStepXp(QuestStep step) async {
    final text = await promptText(
      context,
      title: tr(context, 'Опыт за этап', 'Step XP'),
      label: tr(context, 'Опыт группе', 'XP for the party'),
      initial: '${step.rewardXp}',
    );
    if (text == null) return;
    final xp = max(0, int.tryParse(text.trim()) ?? 0);
    setState(() {
      _steps = [
        for (final s in _steps) s.id == step.id ? s.copyWith(rewardXp: xp) : s,
      ];
    });
  }

  bool get _locked => widget.quest?.rewardsGranted ?? false;

  int get _goldValue => max(0, int.tryParse(_rewardGold.text.trim()) ?? 0);

  int get _xpValue => max(0, int.tryParse(_rewardXp.text.trim()) ?? 0);

  bool get _canGrant => _goldValue > 0 || _xpValue > 0 || _items.isNotEmpty;

  List<String> _rewardPreview(BuildContext context) => [
    if (_goldValue > 0) tr(context, '$_goldValue зм', '$_goldValue gp'),
    for (final e in _items.entries)
      '${_byKey[e.key]?.title(isRu(context)) ?? e.key} ×${e.value}',
  ];

  void _stepItem(String ref, int delta) {
    setState(() {
      final next = (_items[ref] ?? 0) + delta;
      if (next <= 0) {
        _items.remove(ref);
      } else {
        _items[ref] = next;
      }
    });
  }

  Future<void> _pickItems() async {
    final initial = <SrdItem, int>{
      for (final item in _catalogList)
        if (_items[item.id] != null || _items[item.name] != null)
          item: _items[item.id] ?? _items[item.name]!,
    };
    final picked = await showCatalogPicker(
      context,
      items: _catalogList,
      initial: initial,
      confirmLabel: tr(context, 'Добавить в награду', 'Add to reward'),
    );
    if (picked == null || !mounted) return;
    // Предметы вне каталога (старый текст) сохраняются без изменений.
    final known = {
      for (final i in _catalogList) ...[i.id, i.name],
    };
    setState(() {
      final next = {
        for (final e in _items.entries)
          if (!known.contains(e.key)) e.key: e.value,
      };
      for (final e in picked.entries) {
        next[e.key.id] = e.value;
      }
      _items
        ..clear()
        ..addAll(next);
    });
  }

  Widget _rewardItemRow(BuildContext context, String ref, int qty) {
    final item = _byKey[ref];
    return Row(
      children: [
        Expanded(child: Text(item?.title(isRu(context)) ?? ref)),
        IconButton(
          tooltip: tr(context, 'Меньше', 'Less'),
          icon: const Icon(Icons.remove),
          onPressed: _locked ? null : () => _stepItem(ref, -1),
        ),
        Text('$qty'),
        IconButton(
          tooltip: tr(context, 'Больше', 'More'),
          icon: const Icon(Icons.add),
          onPressed: _locked ? null : () => _stepItem(ref, 1),
        ),
        IconButton(
          tooltip: tr(context, 'Убрать', 'Remove'),
          icon: const Icon(Icons.delete_outline),
          onPressed: _locked ? null : () => setState(() => _items.remove(ref)),
        ),
      ],
    );
  }

  void _stepGold(int delta) {
    setState(() => _rewardGold.text = '${max(0, _goldValue + delta)}');
  }

  void _save({bool grant = false}) {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final old = widget.quest;
    final history = [...?old?.history];
    if (old != null && old.status != _status) {
      history.add(
        QuestEvent(
          at: DateTime.now(),
          text: tr(
            context,
            'Статус: ${questStatusLabel(context, old.status)} → '
                '${questStatusLabel(context, _status)}',
            'Status: ${questStatusLabel(context, old.status)} → '
                '${questStatusLabel(context, _status)}',
          ),
        ),
      );
    }
    final saved = Quest(
      id: old?.id ?? newId(),
      title: title,
      description: _description.text.trim(),
      location: _location.text.trim(),
      kind: _kind,
      status: _status,
      steps: _steps,
      history: history,
      rewardXp: max(0, int.tryParse(_rewardXp.text.trim()) ?? 0),
      rewardGold: max(0, int.tryParse(_rewardGold.text.trim()) ?? 0),
      rewardItems: [
        for (final e in _items.entries)
          for (var i = 0; i < e.value; i++) e.key,
      ],
      rewardsGranted: old?.rewardsGranted ?? false,
      splitEqual: _splitEqual,
      grantedXp: old?.grantedXp ?? const {},
    );
    widget.store.saveQuest(saved);
    if (grant) {
      widget.store.grantQuestRewards(saved, questTitle: saved.title);
    }
    Navigator.of(context).pop();
  }

  void _revert() {
    final old = widget.quest;
    if (old == null) return;
    final error = widget.store.revertQuestRewards(old);
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
    setState(() {});
  }

  Future<void> _delete() async {
    final old = widget.quest;
    if (old == null) return;
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить квест?', 'Delete quest?'),
      message: old.title,
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    widget.store.deleteQuest(old.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isNew = widget.quest == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew
              ? tr(context, 'Новый квест', 'New quest')
              : tr(context, 'Квест', 'Quest'),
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
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          TextField(
            controller: _title,
            autofocus: isNew,
            decoration: InputDecoration(
              labelText: tr(context, 'Название', 'Title'),
            ),
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _description,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: tr(context, 'Описание', 'Description'),
            ),
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _location,
            decoration: InputDecoration(
              labelText: tr(context, 'Локация', 'Location'),
            ),
          ),
          SectionTitle(title: tr(context, 'Награды', 'Rewards')),
          TextField(
            controller: _rewardXp,
            enabled: !_locked,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: tr(context, 'Опыт группе', 'XP for party'),
            ),
          ),
          const SizedBox(height: appGap),
          HintText(tr(context, 'Золото в казну', 'Gold to treasury')),
          Row(
            children: [
              for (final d in const [-10, -1, 1, 10]) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _locked || (d < 0 && _goldValue <= 0)
                        ? null
                        : () => _stepGold(d),
                    child: Text(d > 0 ? '+$d' : '$d'),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              SizedBox(
                width: 84,
                child: TextField(
                  controller: _rewardGold,
                  enabled: !_locked,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    suffixText: tr(context, 'зм', 'gp'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: appGap),
          SectionTitle(
            title: tr(context, 'Предметы в казну', 'Items to treasury'),
          ),
          for (final e in _items.entries)
            _rewardItemRow(context, e.key, e.value),
          if (_items.isEmpty)
            HintText(tr(context, 'Предметов нет', 'No items')),
          OutlinedButton.icon(
            onPressed: _locked ? null : _pickItems,
            icon: const Icon(Icons.add),
            label: Text(
              tr(
                context,
                'Добавить предмет из каталога',
                'Add item from catalog',
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _splitEqual,
            onChanged: _locked ? null : (v) => setState(() => _splitEqual = v),
            title: Text(tr(context, 'Делить опыт поровну', 'Split XP equally')),
            subtitle: Text(
              _splitEqual
                  ? tr(
                      context,
                      'Опыт делится поровну между персонажами',
                      'XP is split evenly between characters',
                    )
                  : tr(
                      context,
                      'Выключено: каждый получает полную сумму',
                      'Off: each character gets the full amount',
                    ),
            ),
          ),
          if (_rewardPreview(context).isNotEmpty)
            HintText(
              '${tr(context, 'В казну уйдёт', 'Goes to treasury')}: '
              '${_rewardPreview(context).join(' · ')}',
            ),
          if (widget.quest != null) ...[
            const SizedBox(height: appGap),
            if (!_canGrant && !_locked)
              HintText(
                tr(
                  context,
                  'Добавьте опыт, золото или предметы, чтобы выдать награды',
                  'Add XP, gold or items to grant rewards',
                ),
              ),
            OutlinedButton.icon(
              onPressed: widget.quest!.rewardsGranted || !_canGrant
                  ? null
                  : () => _save(grant: true),
              icon: const Icon(Icons.card_giftcard_outlined),
              label: Text(
                widget.quest!.rewardsGranted
                    ? tr(context, 'Награды выданы', 'Rewards granted')
                    : tr(context, 'Выдать награды', 'Grant rewards'),
              ),
            ),
            if (widget.quest!.rewardsGranted) ...[
              const SizedBox(height: appGap),
              TextButton.icon(
                onPressed: _revert,
                icon: const Icon(Icons.undo),
                label: Text(tr(context, 'Отменить награды', 'Undo rewards')),
              ),
            ],
          ],
          SectionTitle(title: tr(context, 'Тип', 'Type')),
          SegmentedButton<QuestKind>(
            segments: [
              for (final kind in QuestKind.values)
                ButtonSegment<QuestKind>(
                  value: kind,
                  label: Text(questKindLabel(context, kind)),
                ),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          SectionTitle(title: tr(context, 'Статус', 'Status')),
          SegmentedButton<QuestStatus>(
            segments: [
              for (final status in QuestStatus.values)
                ButtonSegment<QuestStatus>(
                  value: status,
                  label: Text(questStatusLabel(context, status)),
                ),
            ],
            selected: {_status},
            onSelectionChanged: (s) => setState(() => _status = s.first),
          ),
          SectionTitle(
            title: tr(context, 'Этапы', 'Steps'),
            actions: [
              IconButton(
                tooltip: tr(context, 'Добавить этап', 'Add step'),
                icon: const Icon(Icons.add),
                onPressed: _addStep,
              ),
            ],
          ),
          if (_steps.isEmpty)
            HintText(tr(context, 'Этапов пока нет', 'No steps yet')),
          for (final step in _steps)
            Row(
              children: [
                Icon(
                  step.done ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    step.title,
                    style: step.done
                        ? textTheme.bodyMedium?.copyWith(
                            decoration: TextDecoration.lineThrough,
                          )
                        : textTheme.bodyMedium,
                  ),
                ),
                IconButton(
                  tooltip: tr(context, 'Опыт за этап', 'Step XP'),
                  icon: const Icon(Icons.stars_outlined),
                  onPressed: () => _editStepXp(step),
                ),
                IconButton(
                  tooltip: tr(context, 'Удалить этап', 'Delete step'),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _steps = [
                      for (final s in _steps)
                        if (s.id != step.id) s,
                    ];
                  }),
                ),
              ],
            ),
          if (widget.quest != null &&
              (widget.quest?.history.isNotEmpty ?? false)) ...[
            SectionTitle(title: tr(context, 'История', 'History')),
            for (final event in widget.quest!.history.reversed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(event.text)),
                    HintText(formatDateTime(event.at)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
