import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../items.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'item_picker.dart';

/// Группы казны: фиксированная таксономия, отображение по категории каталога.
/// Порядок групп — как в промте 06 (п. 3.4). Пустые группы не показываются.
enum TreasuryGroup {
  potions,
  scrolls,
  magic,
  weapons,
  armor,
  consumables,
  treasures,
  other,
}

TreasuryGroup treasuryGroupOf(SrdItem? item) {
  if (item == null) return TreasuryGroup.other;
  return switch (item.category) {
    'potion' => TreasuryGroup.potions,
    'scroll' => TreasuryGroup.scrolls,
    'wondrous-items' ||
    'ring' ||
    'rod' ||
    'staff' ||
    'wand' => TreasuryGroup.magic,
    'weapon' => TreasuryGroup.weapons,
    'ammunition' => TreasuryGroup.consumables,
    'armor' => TreasuryGroup.armor,
    _ => TreasuryGroup.other,
  };
}

String treasuryGroupLabel(BuildContext context, TreasuryGroup group) =>
    switch (group) {
      TreasuryGroup.potions => tr(context, 'Зелья', 'Potions'),
      TreasuryGroup.scrolls => tr(context, 'Свитки', 'Scrolls'),
      TreasuryGroup.magic => tr(context, 'Магические предметы', 'Magic items'),
      TreasuryGroup.weapons => tr(context, 'Оружие', 'Weapons'),
      TreasuryGroup.armor => tr(context, 'Доспехи и щиты', 'Armor and shields'),
      TreasuryGroup.consumables => tr(context, 'Расходуемые', 'Consumables'),
      TreasuryGroup.treasures => tr(
        context,
        'Сокровища и драгоценности',
        'Treasures and gems',
      ),
      TreasuryGroup.other => tr(context, 'Прочее', 'Other'),
    };

/// Казна группы: золото с шагами ±1/±10 и точным вводом, предметы по группам
/// с количествами и удалением (с отменой).
/// Расходуемые предметы: зелья и свитки.
bool isConsumable(SrdItem item) =>
    item.category == 'potion' || item.category == 'scroll';

/// Цена продажи в зм: половина цены каталога (правило 5e), целыми зм.
/// null, если цена неизвестна или выручка меньше 1 зм.
int? sellPriceGp(SrdItem item) {
  final price = item.priceGp;
  if (price == null) return null;
  final half = price / 2;
  return half >= 1 ? half.floor() : null;
}

/// Группы, в которых есть хотя бы одна позиция (B6.1): пустые не показываются.
List<TreasuryGroup> treasuryGroupsPresent(
  Iterable<TreasuryItem> items,
  Map<String, SrdItem> byName,
) {
  final present = {
    for (final t in items) treasuryGroupOf(byName[t.ref]),
  };
  return [
    for (final g in TreasuryGroup.values)
      if (present.contains(g)) g,
  ];
}

class TreasurySection extends StatefulWidget {
  const TreasurySection({super.key, required this.store});

  final AppStore store;

  @override
  State<TreasurySection> createState() => _TreasurySectionState();
}

class _TreasurySectionState extends State<TreasurySection> {
  late final Future<List<SrdItem>> _catalog = loadItems(rootBundle);
  String _segment = 'all';
  final Set<TreasuryGroup> _collapsed = {};

  /// Добавляет выбранные в каталоге предметы. Существующая позиция
  /// (по id каталога или по старому английскому названию) получает
  /// прибавку количества, дубль строки не создаётся.
  Future<void> _addFromCatalog(
    Campaign campaign,
    Map<String, SrdItem> byName,
  ) async {
    final picked = await showCatalogPicker(
      context,
      items: byName.values.toSet().toList(),
      confirmLabel: tr(context, 'Добавить в казну', 'Add to treasury'),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    for (final entry in picked.entries) {
      final item = entry.key;
      TreasuryItem? existing;
      for (final t in campaign.treasury) {
        if (t.ref == item.id || t.ref == item.name) {
          existing = t;
          break;
        }
      }
      final ref = existing?.ref ?? item.id;
      widget.store.setTreasuryQuantity(
        ref,
        (existing?.quantity ?? 0) + entry.value,
      );
    }
    _snack(
      tr(
        context,
        'В казну добавлено: ${picked.values.fold<int>(0, (s, v) => s + v)} шт.',
        'Added to treasury: ${picked.values.fold<int>(0, (s, v) => s + v)} pcs',
      ),
    );
  }

  void _snack(String text, {String? undoLabel, VoidCallback? onUndo}) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text(text),
        action: undoLabel == null || onUndo == null
            ? null
            : SnackBarAction(label: undoLabel, onPressed: onUndo),
      ),
    );
  }

  void _adjustGold(int delta) {
    if (widget.store.adjustGold(delta)) return;
    final gold = widget.store.activeCampaign?.gold ?? 0;
    _snack(
      tr(
        context,
        'Недостаточно золота: доступно $gold зм',
        'Not enough gold: $gold gp available',
      ),
    );
  }

  Future<void> _typeGoldChange() async {
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => const _GoldAmountDialog(),
    );
    if (!mounted || result == null) return;
    final (amount, reason) = result;
    if (amount == 0) return;
    if (widget.store.adjustGold(amount, reason: reason)) return;
    final gold = widget.store.activeCampaign?.gold ?? 0;
    _snack(
      tr(
        context,
        'Недостаточно золота: доступно $gold зм',
        'Not enough gold: $gold gp available',
      ),
    );
  }

  void _undoOp(TreasuryOperation op) {
    final error = widget.store.undoTreasuryOp(op.id);
    if (error != null) _snack(error);
  }

  Widget _opsSection(BuildContext context, Campaign campaign) {
    final textTheme = Theme.of(context).textTheme;
    final ops = campaign.treasuryOps.reversed.take(50).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          title: tr(context, 'Операции казны', 'Treasury operations'),
        ),
        if (ops.isEmpty)
          HintText(tr(context, 'Операций пока нет', 'No operations yet')),
        for (final op in ops)
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HintText(
                        '${formatDateTime(op.at)}'
                        '${op.reversedBy != null ? ' · отменено' : ''}',
                      ),
                      Text(op.reason, style: textTheme.titleSmall),
                      Text(_opDetails(op)),
                    ],
                  ),
                ),
                if (op.reversedBy == null && op.kind != TreasuryOpKind.reverse)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => _undoOp(op),
                    child: Text(tr(context, 'Отменить', 'Undo')),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _opDetails(TreasuryOperation op) {
    final parts = <String>[
      if (op.goldDelta != 0)
        '${op.goldDelta > 0 ? '+' : '−'}${op.goldDelta.abs()} зм',
      for (final e in op.itemDeltas.entries)
        '${e.key} ${e.value > 0 ? '+' : '−'}${e.value.abs()}',
    ];
    return parts.isEmpty ? '—' : parts.join(', ');
  }

  void _removeAll(TreasuryItem item, String name) {
    widget.store.setTreasuryQuantity(item.ref, 0);
    _snack(
      tr(context, '$name убран из казны', '$name removed from treasury'),
      undoLabel: tr(context, 'Отменить', 'Undo'),
      onUndo: () => widget.store.setTreasuryQuantity(item.ref, item.quantity),
    );
  }

  void _stepDown(
    TreasuryItem item,
    String name, {
    String reason = 'Ручная правка',
  }) {
    final next = item.quantity - 1;
    widget.store.setTreasuryQuantity(item.ref, next, reason: reason);
    if (next > 0) return;
    _snack(
      tr(context, '$name убран из казны', '$name removed from treasury'),
      undoLabel: tr(context, 'Отменить', 'Undo'),
      onUndo: () => widget.store.setTreasuryQuantity(item.ref, 1),
    );
  }

  Future<void> _showDetails(SrdItem? item, TreasuryItem entry) async {
    final name = item?.nameRu ?? entry.ref;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              HintText(item?.name ?? entry.ref),
              const SizedBox(height: 8),
              Text(treasuryGroupLabel(context, treasuryGroupOf(item))),
              if (item?.effectRu != null) ...[
                const SizedBox(height: 8),
                Text(item!.effectRu!),
              ],
              if (item?.diceText != null)
                HintText(
                  tr(
                    context,
                    'Кубы: ${item!.diceText}',
                    'Dice: ${item.diceText}',
                  ),
                ),
              if (item?.durationText != null)
                HintText(
                  tr(
                    context,
                    'Длительность: ${item!.durationText}',
                    'Duration: ${item.durationText}',
                  ),
                ),
              if (item?.sourceRef != null) HintText(item!.sourceRef!),
              if (item?.cost != null)
                HintText(
                  tr(context, 'Цена: ${item!.cost}', 'Price: ${item.cost}'),
                ),
              if (item?.damage != null)
                HintText(
                  tr(
                    context,
                    'Урон: ${item!.damage}',
                    'Damage: ${item.damage}',
                  ),
                ),
              const SizedBox(height: 8),
              if (item == null)
                Text(tr(context, 'Нет в каталоге', 'Not in catalog'))
              else if ((item.descRu ?? const []).isEmpty)
                Text(tr(context, 'Описание уточняется', 'Description pending'))
              else
                for (final line in item.descRu!) Text(line),
            ],
          ),
        ),
        actions: [
          if (item != null && isConsumable(item))
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _stepDown(
                  entry,
                  name,
                  reason: tr(context, 'Использовано: $name', 'Used: $name'),
                );
              },
              child: Text(tr(context, 'Использовать', 'Use')),
            ),
          if (item != null && sellPriceGp(item) != null)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _sell(entry, name, item);
              },
              child: Text(
                tr(
                  context,
                  'Продать за ${sellPriceGp(item)} зм',
                  'Sell for ${sellPriceGp(item)} gp',
                ),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr(context, 'Закрыть', 'Close')),
          ),
        ],
      ),
    );
  }

  /// Продажа: одна единица уходит из казны, золото приходит по половине цены.
  void _sell(TreasuryItem entry, String name, SrdItem item) {
    final price = sellPriceGp(item);
    if (price == null) return;
    widget.store.adjustGold(
      price,
      reason: tr(context, 'Продажа: $name', 'Sold: $name'),
    );
    _stepDown(
      entry,
      name,
      reason: tr(context, 'Продажа: $name', 'Sold: $name'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final campaign = widget.store.activeCampaign;
        if (campaign == null) return const SizedBox.shrink();
        return FutureBuilder<List<SrdItem>>(
          future: _catalog,
          builder: (context, snapshot) {
            // Ключи: id каталога (новые записи) и английское название
            // (записи старого формата), чтобы оба находились.
            final byName = <String, SrdItem>{
              for (final item in snapshot.data ?? const <SrdItem>[]) ...{
                item.id: item,
                item.name: item,
              },
            };
            // Старые записи по английскому названию переходят на id один раз.
            final toId = <String, String>{
              for (final item in snapshot.data ?? const <SrdItem>[])
                if (item.name != item.id) item.name: item.id,
            };
            if (toId.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => widget.store.canonicalizeTreasuryRefs(toId),
              );
            }
            return _body(context, campaign, byName);
          },
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    Campaign campaign,
    Map<String, SrdItem> byName,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final all = campaign.treasury;
    final totalPieces = all.fold<int>(0, (sum, t) => sum + t.quantity);
    final potions = all
        .where((t) => treasuryGroupOf(byName[t.ref]) == TreasuryGroup.potions)
        .length;
    final scrolls = all
        .where((t) => treasuryGroupOf(byName[t.ref]) == TreasuryGroup.scrolls)
        .length;
    final visible = [
      for (final t in all)
        if (_segment == 'all' ||
            (_segment == 'potions' &&
                treasuryGroupOf(byName[t.ref]) == TreasuryGroup.potions) ||
            (_segment == 'scrolls' &&
                treasuryGroupOf(byName[t.ref]) == TreasuryGroup.scrolls))
          t,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title: tr(context, 'Золото', 'Gold')),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: _typeGoldChange,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    tr(
                      context,
                      'Золото: ${campaign.gold} зм',
                      'Gold: ${campaign.gold} gp',
                    ),
                    style: textTheme.titleMedium,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final step in const [-10, -1, 1, 10])
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () => _adjustGold(step),
                        child: Text(step > 0 ? '+$step' : '$step'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        SectionTitle(
          title: tr(context, 'Предметы', 'Items'),
          actions: [
            HintText(
              tr(context, 'Всего: $totalPieces шт.', 'Total: $totalPieces pcs'),
            ),
          ],
        ),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
              value: 'all',
              label: Text(
                tr(context, 'Все · ${all.length}', 'All · ${all.length}'),
              ),
            ),
            ButtonSegment(
              value: 'potions',
              label: Text(
                tr(context, 'Зелья · $potions', 'Potions · $potions'),
              ),
            ),
            ButtonSegment(
              value: 'scrolls',
              label: Text(
                tr(context, 'Свитки · $scrolls', 'Scrolls · $scrolls'),
              ),
            ),
          ],
          selected: {_segment},
          onSelectionChanged: (s) => setState(() => _segment = s.first),
        ),
        const SizedBox(height: appGap),
        OutlinedButton.icon(
          onPressed: () => _addFromCatalog(campaign, byName),
          icon: const Icon(Icons.add),
          label: Text(
            tr(
              context,
              'Добавить предмет из каталога',
              'Add item from catalog',
            ),
          ),
        ),
        const SizedBox(height: appGap),
        if (visible.isEmpty) HintText(tr(context, 'Предметов нет', 'No items')),
        for (final group in TreasuryGroup.values)
          ..._groupRows(context, group, visible, byName),
        const SizedBox(height: appGap),
        _opsSection(context, campaign),
      ],
    );
  }

  List<Widget> _groupRows(
    BuildContext context,
    TreasuryGroup group,
    List<TreasuryItem> visible,
    Map<String, SrdItem> byName,
  ) {
    final items = [
      for (final t in visible)
        if (treasuryGroupOf(byName[t.ref]) == group) t,
    ];
    items.sort(
      (a, b) => _displayName(a, byName).compareTo(_displayName(b, byName)),
    );
    if (items.isEmpty) return const [];
    final collapsed = _collapsed.contains(group);
    final count = items.fold<int>(0, (sum, t) => sum + t.quantity);
    return [
      InkWell(
        onTap: () => setState(() {
          if (collapsed) {
            _collapsed.remove(group);
          } else {
            _collapsed.add(group);
          }
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '${treasuryGroupLabel(context, group)} · $count',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ),
      if (!collapsed)
        for (final item in items) _itemRow(context, item, byName),
    ];
  }

  String _displayName(TreasuryItem t, Map<String, SrdItem> byName) =>
      byName[t.ref]?.nameRu ?? t.ref;

  Widget _itemRow(
    BuildContext context,
    TreasuryItem item,
    Map<String, SrdItem> byName,
  ) {
    final catalog = byName[item.ref];
    final name = _displayName(item, byName);
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _showDetails(catalog, item),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: textTheme.titleSmall),
                  HintText(
                    catalog == null
                        ? tr(context, 'Нет в каталоге', 'Not in catalog')
                        : treasuryGroupLabel(context, treasuryGroupOf(catalog)),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: tr(context, 'Уменьшить', 'Decrease'),
            icon: const Icon(Icons.remove),
            onPressed: () => _stepDown(item, name),
          ),
          Text('${item.quantity}'),
          IconButton(
            tooltip: tr(context, 'Увеличить', 'Increase'),
            icon: const Icon(Icons.add),
            onPressed: () =>
                widget.store.setTreasuryQuantity(item.ref, item.quantity + 1),
          ),
          IconButton(
            tooltip: tr(context, 'Удалить весь запас', 'Remove all'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _removeAll(item, name),
          ),
        ],
      ),
    );
  }
}

/// Точная сумма золота: знак задаёт направление, причина — чипом или строкой.
class _GoldAmountDialog extends StatefulWidget {
  const _GoldAmountDialog();

  @override
  State<_GoldAmountDialog> createState() => _GoldAmountDialogState();
}

class _GoldAmountDialogState extends State<_GoldAmountDialog> {
  static const _presets = [
    'Покупка',
    'Услуги',
    'Продажа',
    'Награда',
    'Ручная правка',
  ];
  final _amount = TextEditingController();
  final _custom = TextEditingController();
  String _preset = 'Ручная правка';

  @override
  void dispose() {
    _amount.dispose();
    _custom.dispose();
    super.dispose();
  }

  void _apply() {
    final amount = int.tryParse(_amount.text.trim());
    if (amount == null || amount == 0) {
      Navigator.of(context).pop();
      return;
    }
    final custom = _custom.text.trim();
    Navigator.of(context).pop((amount, custom.isEmpty ? _preset : custom));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr(context, 'Изменить золото', 'Change gold')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              autofocus: true,
              decoration: InputDecoration(
                labelText: tr(
                  context,
                  'Сумма: + получить, − потратить',
                  'Amount: + receive, − spend',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in _presets)
                  ChoiceChip(
                    label: Text(p),
                    selected: _preset == p,
                    onSelected: (_) => setState(() => _preset = p),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _custom,
              decoration: InputDecoration(
                labelText: tr(context, 'Своя причина', 'Custom reason'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr(context, 'Отмена', 'Cancel')),
        ),
        FilledButton(
          onPressed: _apply,
          child: Text(tr(context, 'Применить', 'Apply')),
        ),
      ],
    );
  }
}
