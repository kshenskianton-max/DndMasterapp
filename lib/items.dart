import 'dart:convert';

import 'package:flutter/services.dart';

/// Предмет справочника SRD 2014: снаряжение или магический предмет.
class SrdItem {
  const SrdItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.sub,
    this.cost,
    this.weight,
    this.damage,
    this.range,
    this.properties = const [],
    this.rarity,
    this.desc = const [],
    this.nameRu,
    this.descRu,
    this.descSource,
    this.effectRu,
    this.diceText,
    this.durationText,
    this.sourceRef,
  });

  factory SrdItem.fromJson(Map<String, dynamic> json) => SrdItem(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: json['kind'] as String,
    category: json['category'] as String,
    sub: json['sub'] as String? ?? '',
    cost: json['cost'] as String?,
    weight: (json['weight'] as num?)?.toDouble(),
    damage: json['damage'] as String?,
    range: json['range'] as String?,
    properties: [
      for (final p in json['properties'] as List<dynamic>? ?? const [])
        p as String,
    ],
    rarity: json['rarity'] as String?,
    desc: [
      for (final d in json['desc'] as List<dynamic>? ?? const []) d as String,
    ],
    nameRu: json['nameRu'] as String?,
    descRu: (json['descRu'] as List<dynamic>?)
        ?.map((d) => d as String)
        .toList(),
    descSource: json['descSource'] as String?,
    effectRu: json['effectRu'] as String?,
    diceText: json['diceText'] as String?,
    durationText: json['durationText'] as String?,
    sourceRef: json['sourceRef'] as String?,
  );

  final String id;
  final String name;

  /// 'equipment' — снаряжение, 'magic' — магический предмет.
  final String kind;

  /// Категория из 5e-database (weapon, armor, potion, ...).
  final String category;

  /// Подкатегория: простое/воинское оружие, ближний/дальний бой.
  final String sub;
  final String? cost;
  final double? weight;
  final String? damage;
  final String? range;
  final List<String> properties;
  final String? rarity;
  final List<String> desc;

  /// Русское название; null, если перевод ещё не добавлен.
  final String? nameRu;

  /// Русский текст описания (абзацы); null, если описание ещё не переведено.
  final List<String>? descRu;

  /// Источник русского описания: 'palihov' (CC-BY-SA-4.0) или 'own'.
  final String? descSource;

  /// Механический эффект своими словами (русский); null — не подтверждён.
  final String? effectRu;

  /// Формула кубов, например «2к4 + 2»; null, если её нет.
  final String? diceText;

  /// Длительность, например «1 час» или «Мгновенно»; null, если не задана.
  final String? durationText;

  /// Источник механики, например «SRD 5.1».
  final String? sourceRef;

  bool get isMagic => kind == 'magic';

  /// Цена в зм по полю [cost] каталога; null, если цена не указана.
  /// Медь, серебро, электрум и платина переводятся по курсу 5e.
  double? get priceGp {
    final match = RegExp(r'^([\d.]+)\s*(cp|sp|ep|gp|pp)$')
        .firstMatch((cost ?? '').trim());
    if (match == null) return null;
    final amount = double.tryParse(match.group(1)!);
    if (amount == null) return null;
    const perGp = {'cp': 0.01, 'sp': 0.1, 'ep': 0.5, 'gp': 1.0, 'pp': 10.0};
    return amount * perGp[match.group(2)!]!;
  }

  /// Название для показа: русское, если [ru] и перевод есть.
  String title(bool ru) => ru && nameRu != null ? nameRu! : name;

  /// Абзацы описания: русские, если [ru] и перевод есть, иначе английские.
  List<String> body(bool ru) => ru && descRu != null ? descRu! : desc;
}

List<SrdItem> parseItems(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  return [
    for (final item in list) SrdItem.fromJson(item as Map<String, dynamic>),
  ];
}

/// Каталог с механикой из item_mechanics.json (сливается по id).
/// Записи без механики остаются как были.
Future<List<SrdItem>> loadItems(AssetBundle bundle) async {
  final raw = await bundle.loadString('assets/data/srd_items.json');
  final mechanics = await loadMechanics(bundle);
  final list = jsonDecode(raw) as List<dynamic>;
  return [
    for (final item in list)
      SrdItem.fromJson({
        ...item as Map<String, dynamic>,
        ...?mechanics[item['id']],
      }),
  ];
}

Future<Map<String, Map<String, dynamic>>> loadMechanics(
  AssetBundle bundle,
) async {
  final raw = await bundle.loadString('assets/data/item_mechanics.json');
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return {
    for (final e in map.entries) e.key: e.value as Map<String, dynamic>,
  };
}
