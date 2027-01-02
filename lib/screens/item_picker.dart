import 'package:material_ui/material_ui.dart';

import '../items.dart';
import '../widgets.dart';
import 'treasury_section.dart';

/// Единый выбор предмета из каталога (промт 06, п. 3.7).
///
/// Возвращает карту «предмет → количество» (только количество > 0)
/// или null, если лист закрыт без подтверждения.
Future<Map<SrdItem, int>?> showCatalogPicker(
  BuildContext context, {
  required List<SrdItem> items,
  required String confirmLabel,
  Map<SrdItem, int> initial = const {},
}) {
  return showModalBottomSheet<Map<SrdItem, int>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CatalogPickerSheet(
      items: items,
      confirmLabel: confirmLabel,
      initial: initial,
    ),
  );
}

class _CatalogPickerSheet extends StatefulWidget {
  const _CatalogPickerSheet({
    required this.items,
    required this.confirmLabel,
    required this.initial,
  });

  final List<SrdItem> items;
  final String confirmLabel;
  final Map<SrdItem, int> initial;

  @override
  State<_CatalogPickerSheet> createState() => _CatalogPickerSheetState();
}

class _CatalogPickerSheetState extends State<_CatalogPickerSheet> {
  late final Map<SrdItem, int> _selected = {...widget.initial};
  String _query = '';
  TreasuryGroup? _group;

  bool _matches(SrdItem item) {
    if (_group != null && treasuryGroupOf(item) != _group) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return item.name.toLowerCase().contains(q) ||
        (item.nameRu ?? '').toLowerCase().contains(q);
  }

  void _change(SrdItem item, int delta) {
    setState(() {
      final next = (_selected[item] ?? 0) + delta;
      if (next <= 0) {
        _selected.remove(item);
      } else {
        _selected[item] = next;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ru = isRu(context);
    final visible = [
      for (final item in widget.items)
        if (_matches(item)) item,
    ]..sort((a, b) => a.title(ru).compareTo(b.title(ru)));
    final height = MediaQuery.sizeOf(context).height * 0.7;
    return SizedBox(
      height: height,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(appGap),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: tr(context, 'Поиск по названию', 'Search by name'),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: appGap),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(tr(context, 'Все', 'All')),
                    selected: _group == null,
                    onSelected: (_) => setState(() => _group = null),
                  ),
                ),
                for (final g in TreasuryGroup.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(treasuryGroupLabel(context, g)),
                      selected: _group == g,
                      onSelected: (_) => setState(() => _group = g),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: HintText(
                      tr(context, 'Ничего не найдено', 'Nothing found'),
                    ),
                  )
                : ListView(
                    children: [
                      for (final item in visible)
                        _PickerRow(
                          item: item,
                          qty: _selected[item] ?? 0,
                          onChange: (d) => _change(item, d),
                        ),
                    ],
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(appGap),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr(
                      context,
                      'Выбрано предметов: ${_selected.length}',
                      'Selected items: ${_selected.length}',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(tr(context, 'Отмена', 'Cancel')),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(_selected),
                  child: Text(widget.confirmLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.item,
    required this.qty,
    required this.onChange,
  });

  final SrdItem item;
  final int qty;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final ru = isRu(context);
    final group = treasuryGroupLabel(context, treasuryGroupOf(item));
    final cost = item.cost;
    return ListTile(
      title: Text(item.title(ru)),
      subtitle: Text(cost == null ? group : '$group · $cost'),
      trailing: qty == 0
          ? IconButton(
              tooltip: tr(context, 'Добавить', 'Add'),
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => onChange(1),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: tr(context, 'Меньше', 'Less'),
                  icon: const Icon(Icons.remove),
                  onPressed: () => onChange(-1),
                ),
                Text('$qty'),
                IconButton(
                  tooltip: tr(context, 'Больше', 'More'),
                  icon: const Icon(Icons.add),
                  onPressed: () => onChange(1),
                ),
              ],
            ),
    );
  }
}
