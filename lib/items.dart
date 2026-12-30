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

  bool get isMagic => kind == 'magic';
}

List<SrdItem> parseItems(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  return [
    for (final item in list) SrdItem.fromJson(item as Map<String, dynamic>),
  ];
}

Future<List<SrdItem>> loadItems(AssetBundle bundle) async {
  return parseItems(await bundle.loadString('assets/data/srd_items.json'));
}
