import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../items.dart';
import '../store.dart';
import '../widgets.dart';
import 'favorite_button.dart';

/// Категории справочника для фильтров. Ключ — фильтр, значение — подпись.
const Map<String, (String, String)> _filters = {
  'weapon': ('Оружие', 'Weapons'),
  'armor': ('Доспехи', 'Armor'),
  'gear': ('Снаряжение', 'Gear'),
  'tools': ('Инструменты', 'Tools'),
  'mounts': ('Транспорт', 'Mounts'),
  'magic': ('Магия', 'Magic'),
};

String _filterOf(SrdItem item) {
  if (item.isMagic) return 'magic';
  return switch (item.category) {
    'weapon' || 'ammunition' => 'weapon',
    'armor' => 'armor',
    'adventuring-gear' => 'gear',
    'tools' => 'tools',
    'mounts-and-vehicles' => 'mounts',
    _ => 'gear',
  };
}

String _categoryLabel(BuildContext context, String category) {
  return switch (category) {
    'weapon' => tr(context, 'Оружие', 'Weapon'),
    'armor' => tr(context, 'Доспех', 'Armor'),
    'adventuring-gear' => tr(context, 'Снаряжение', 'Adventuring gear'),
    'tools' => tr(context, 'Инструмент', 'Tool'),
    'mounts-and-vehicles' => tr(context, 'Транспорт', 'Mount or vehicle'),
    'ammunition' => tr(context, 'Боеприпасы', 'Ammunition'),
    'wondrous-items' => tr(context, 'Чудесный предмет', 'Wondrous item'),
    'ring' => tr(context, 'Кольцо', 'Ring'),
    'potion' => tr(context, 'Зелье', 'Potion'),
    'wand' => tr(context, 'Жезл', 'Wand'),
    'staff' => tr(context, 'Посох', 'Staff'),
    'rod' => tr(context, 'Стержень', 'Rod'),
    'scroll' => tr(context, 'Свиток', 'Scroll'),
    _ => category,
  };
}

String _weightLabel(double weight) {
  return weight == weight.roundToDouble()
      ? weight.toInt().toString()
      : weight.toString();
}

String _rarityLabel(BuildContext context, String rarity) {
  return switch (rarity) {
    'Common' => tr(context, 'обычный', 'common'),
    'Uncommon' => tr(context, 'необычный', 'uncommon'),
    'Rare' => tr(context, 'редкий', 'rare'),
    'Very Rare' => tr(context, 'очень редкий', 'very rare'),
    'Legendary' => tr(context, 'легендарный', 'legendary'),
    'Artifact' => tr(context, 'артефакт', 'artifact'),
    'Varies' => tr(context, 'зависит', 'varies'),
    _ => rarity,
  };
}

const Map<String, String> _subRu = {
  'Simple Melee': 'Простое ближнее',
  'Simple Ranged': 'Простое дальнобойное',
  'Martial Melee': 'Воинское ближнее',
  'Martial Ranged': 'Воинское дальнобойное',
};

const Map<String, String> _damageTypeRu = {
  'Bludgeoning': 'дробящий',
  'Piercing': 'колющий',
  'Slashing': 'рубящий',
};

/// Подкатегория оружия по-русски (для неизвестных значений — как есть).
String itemSubLabel(BuildContext context, String sub) {
  if (!isRu(context)) return sub;
  return _subRu[sub] ?? sub;
}

/// Стоимость: «2 gp» → «2 зм». Монеты: cp/sp/gp/ep/pp.
String _costLabel(BuildContext context, String cost) {
  if (!isRu(context)) return cost;
  final m = RegExp(r'^([\d,]+)\s*(cp|sp|gp|ep|pp)$').firstMatch(cost);
  if (m == null) return cost;
  const coins = {
    'cp': 'мм',
    'sp': 'см',
    'gp': 'зм',
    'ep': 'эм',
    'pp': 'пм',
  };
  return '${m.group(1)} ${coins[m.group(2)]}';
}

/// Урон: «1d4 Bludgeoning» → «1к4 дробящий».
String _damageLabel(BuildContext context, String damage) {
  if (!isRu(context)) return damage;
  final m = RegExp(r'^(\d*)d(\d+)\s+(\w+)$').firstMatch(damage);
  if (m != null) {
    final dice = '${m.group(1)}к${m.group(2)}';
    return '$dice ${_damageTypeRu[m.group(3)] ?? m.group(3)}';
  }
  final flat = RegExp(r'^(\d+)\s+(\w+)$').firstMatch(damage);
  if (flat != null) {
    return '${flat.group(1)} ${_damageTypeRu[flat.group(2)] ?? flat.group(2)}';
  }
  return damage;
}

/// Дистанция: «80/320 ft» → «80/320 фт.».
String _rangeLabel(BuildContext context, String range) {
  if (!isRu(context)) return range;
  return range.replaceAll(' ft', ' фт.');
}

/// Справочник предметов: поиск, фильтры и карточка.
class ItemsView extends StatefulWidget {
  const ItemsView({super.key, required this.store});

  final AppStore store;

  @override
  State<ItemsView> createState() => _ItemsViewState();
}

class _ItemsViewState extends State<ItemsView> {
  late final Future<List<SrdItem>> _items = loadItems(rootBundle);
  String _query = '';
  String? _filter;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SrdItem>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.error_outline,
            message: tr(context, 'Не удалось загрузить', 'Failed to load'),
          );
        }
        final all = snapshot.data;
        if (all == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final q = _query.trim().toLowerCase();
        final visible = [
          for (final item in all)
            if ((_filter == null || _filterOf(item) == _filter) &&
                (q.isEmpty ||
                    item.name.toLowerCase().contains(q) ||
                    (item.nameRu ?? '').toLowerCase().contains(q)))
              item,
        ];
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(appGap, appGap, appGap, 0),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: tr(context, 'Поиск предметов', 'Search items'),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(appGap),
              child: Row(
                children: [
                  for (final entry in _filters.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          tr(context, entry.value.$1, entry.value.$2),
                        ),
                        selected: _filter == entry.key,
                        onSelected: (_) => setState(() {
                          _filter = _filter == entry.key ? null : entry.key;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      message: tr(
                        context,
                        'Ничего не найдено',
                        'Nothing found',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        appGap,
                        0,
                        appGap,
                        appGap,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        return _ItemTile(
                          key: ValueKey(item.id),
                          item: item,
                          store: widget.store,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({super.key, required this.item, required this.store});

  final AppStore store;

  final SrdItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final details = <String>[
      _categoryLabel(context, item.category),
      if (item.isMagic && item.rarity != null)
        _rarityLabel(context, item.rarity!),
      if (item.cost != null) _costLabel(context, item.cost!),
    ];
    return AppCard(
      onTap: () {
        store.addRecent(itemKey(item.id));
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ItemPage(item: item, store: store),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title(isRu(context)), style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(details.join(' · '), style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Карточка предмета: характеристики и описание.
class ItemPage extends StatelessWidget {
  const ItemPage({super.key, required this.item, this.store});

  final SrdItem item;
  final AppStore? store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rows = <(String, String)>[
      (
        tr(context, 'Категория', 'Category'),
        _categoryLabel(context, item.category),
      ),
      if (item.sub.isNotEmpty)
        (tr(context, 'Тип', 'Type'), itemSubLabel(context, item.sub)),
      if (item.rarity != null)
        (
          tr(context, 'Редкость', 'Rarity'),
          _rarityLabel(context, item.rarity!),
        ),
      if (item.cost != null)
        (tr(context, 'Стоимость', 'Cost'), _costLabel(context, item.cost!)),
      if (item.weight != null)
        (
          tr(context, 'Вес', 'Weight'),
          '${_weightLabel(item.weight!)} ${tr(context, 'фунт', 'lb.')}',
        ),
      if (item.damage != null)
        (tr(context, 'Урон', 'Damage'), _damageLabel(context, item.damage!)),
      if (item.range != null)
        (tr(context, 'Дистанция', 'Range'), _rangeLabel(context, item.range!)),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(item.title(isRu(context))),
        actions: [
          if (store != null)
            FavoriteButton(store: store!, itemKey: itemKey(item.id)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(row.$1, style: textTheme.labelLarge),
                  ),
                  Expanded(child: Text(row.$2)),
                ],
              ),
            ),
          if (item.properties.isNotEmpty) ...[
            SectionTitle(title: tr(context, 'Свойства', 'Properties')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final p in item.properties) Chip(label: Text(p))],
            ),
          ],
          if (item.body(isRu(context)).isNotEmpty) ...[
            SectionTitle(title: tr(context, 'Описание', 'Description')),
            for (final paragraph in item.body(isRu(context)))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(paragraph, style: textTheme.bodyMedium),
              ),
          ],
          const SizedBox(height: appGap),
          HintText(
            tr(
              context,
              'Текст правил: SRD 5.1 (CC-BY 4.0). Русские описания снаряжения: '
                  'палиховский SRD RU (CC-BY-SA 4.0). См. настройки.',
              'Rules text: SRD 5.1 (CC-BY 4.0). Russian gear descriptions: '
                  'palikhov SRD RU (CC-BY-SA 4.0). See settings.',
            ),
          ),
        ],
      ),
    );
  }
}
