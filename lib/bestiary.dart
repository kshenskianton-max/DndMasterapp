import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Существо из SRD 5.1 (редакция 2014). Данные только для чтения.
class Monster {
  const Monster({
    required this.id,
    required this.name,
    required this.size,
    required this.type,
    required this.category,
    required this.alignment,
    required this.cr,
    required this.xp,
    required this.pb,
    required this.ac,
    required this.acType,
    required this.hp,
    required this.hitDice,
    required this.speed,
    required this.abilities,
    required this.proficiencies,
    required this.resistances,
    required this.immunities,
    required this.vulnerabilities,
    required this.conditionImmunities,
    required this.senses,
    required this.languages,
    required this.traits,
    required this.actions,
    required this.legendary,
  });

  factory Monster.fromJson(Map<String, dynamic> json) {
    List<String> strings(String key) => [
      for (final v in json[key] as List<dynamic>) v as String,
    ];
    List<MonsterEntry> entries(String key) => [
      for (final v in json[key] as List<dynamic>)
        MonsterEntry.fromJson(v as Map<String, dynamic>),
    ];
    return Monster(
      id: json['id'] as String,
      name: json['name'] as String,
      size: json['size'] as String,
      type: json['type'] as String,
      category: json['category'] as String,
      alignment: json['alignment'] as String,
      cr: (json['cr'] as num).toDouble(),
      xp: json['xp'] as int,
      pb: json['pb'] as int,
      ac: json['ac'] as int,
      acType: json['acType'] as String,
      hp: json['hp'] as int,
      hitDice: json['hitDice'] as String,
      speed: _stringMap(json['speed']),
      abilities: [for (final v in json['abilities'] as List<dynamic>) v as int],
      proficiencies: [
        for (final v in json['proficiencies'] as List<dynamic>)
          MonsterProficiency(
            name: (v as Map<String, dynamic>)['name'] as String,
            value: v['value'] as int,
          ),
      ],
      resistances: strings('resistances'),
      immunities: strings('immunities'),
      vulnerabilities: strings('vulnerabilities'),
      conditionImmunities: strings('conditionImmunities'),
      senses: _stringMap(json['senses']),
      languages: json['languages'] as String,
      traits: entries('traits'),
      actions: entries('actions'),
      legendary: entries('legendary'),
    );
  }

  final String id;
  final String name;
  final String size;
  final String type;

  /// Категория раздела бестиария: humanoid, beast, undead, dragon, monster.
  final String category;
  final String alignment;
  final double cr;
  final int xp;
  final int pb;
  final int ac;
  final String acType;
  final int hp;
  final String hitDice;
  final Map<String, String> speed;

  /// Сила, Ловкость, Телосложение, Интеллект, Мудрость, Харизма.
  final List<int> abilities;
  final List<MonsterProficiency> proficiencies;
  final List<String> resistances;
  final List<String> immunities;
  final List<String> vulnerabilities;
  final List<String> conditionImmunities;
  final Map<String, String> senses;
  final String languages;
  final List<MonsterEntry> traits;
  final List<MonsterEntry> actions;
  final List<MonsterEntry> legendary;
}

class MonsterProficiency {
  const MonsterProficiency({required this.name, required this.value});

  final String name;
  final int value;
}

class MonsterEntry {
  const MonsterEntry({required this.name, required this.desc});

  factory MonsterEntry.fromJson(Map<String, dynamic> json) =>
      MonsterEntry(name: json['name'] as String, desc: json['desc'] as String);

  final String name;
  final String desc;
}

/// Словарь строк из JSON: числа в значениях приводятся к строке.
Map<String, String> _stringMap(Object? raw) {
  final map = raw as Map<dynamic, dynamic>? ?? const <dynamic, dynamic>{};
  return {for (final e in map.entries) '${e.key}': '${e.value}'};
}

/// Разбор JSON бестиария. Вынесен отдельно, чтобы выполнять в изоляте.
List<Monster> parseMonsters(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  return [
    for (final item in list) Monster.fromJson(item as Map<String, dynamic>),
  ];
}

/// Загрузка бестиария из ассетов (разбор — в отдельном изоляте).
Future<List<Monster>> loadBestiary(AssetBundle bundle) async {
  final raw = await bundle.loadString('assets/data/srd_monsters.json');
  return compute(parseMonsters, raw);
}

/// Показатель опасности в виде дроби для 1/8, 1/4 и 1/2.
String crLabel(double cr) {
  if (cr == 0.125) return '1/8';
  if (cr == 0.25) return '1/4';
  if (cr == 0.5) return '1/2';
  return cr.toStringAsFixed(0);
}

/// Модификатор характеристики: (значение − 10) / 2, округлено вниз.
int abilityModifier(int score) => ((score - 10) / 2).floor();

String signed(int value) => value >= 0 ? '+$value' : '$value';
