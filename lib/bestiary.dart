import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// Существо из SRD 5.1 (редакция 2014). Данные только для чтения.
class Monster {
  const Monster({
    required this.id,
    required this.name,
    required this.nameRu,
    this.ru,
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

  factory Monster.fromJson(Map<String, dynamic> json, {MonsterRu? ru}) {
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
      nameRu: json['nameRu'] as String? ?? json['name'] as String,
      ru: ru,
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
  final String nameRu;

  /// Русский перевод карточки (части srd_monsters_ru_part*.json), если есть.
  final MonsterRu? ru;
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

  /// Запись из русского файла: текст лежит в поле `text`.
  factory MonsterEntry.fromRuJson(Map<String, dynamic> json) =>
      MonsterEntry(name: json['name'] as String, desc: json['text'] as String);

  final String name;
  final String desc;
}

/// Русский перевод существа. Переведён вручную, не вычитан.
class MonsterRu {
  const MonsterRu({
    required this.typeRu,
    required this.acNote,
    required this.hpFormula,
    required this.speed,
    required this.senses,
    required this.languages,
    required this.saves,
    required this.skills,
    required this.resistances,
    required this.immunities,
    required this.vulnerabilities,
    required this.conditionImmunities,
    required this.traits,
    required this.actions,
    required this.reactions,
    required this.legendary,
  });

  factory MonsterRu.fromJson(Map<String, dynamic> json) {
    List<MonsterEntry> entries(String key) => [
      for (final v in json[key] as List<dynamic>? ?? const <dynamic>[])
        MonsterEntry.fromRuJson(v as Map<String, dynamic>),
    ];
    String text(String key) => json[key] as String? ?? '';
    return MonsterRu(
      typeRu: text('typeRu'),
      acNote: text('acNote'),
      hpFormula: text('hpFormula'),
      speed: text('speed'),
      senses: text('senses'),
      languages: text('languages'),
      saves: text('saves'),
      skills: text('skills'),
      resistances: text('resistances'),
      immunities: text('immunities'),
      vulnerabilities: text('vulnerabilities'),
      conditionImmunities: text('conditionImmunities'),
      traits: entries('traits'),
      actions: entries('actions'),
      reactions: entries('reactions'),
      legendary: entries('legendary'),
    );
  }

  final String typeRu;
  final String acNote;
  final String hpFormula;
  final String speed;
  final String senses;
  final String languages;
  final String saves;
  final String skills;
  final String resistances;
  final String immunities;
  final String vulnerabilities;
  final String conditionImmunities;
  final List<MonsterEntry> traits;
  final List<MonsterEntry> actions;
  final List<MonsterEntry> reactions;
  final List<MonsterEntry> legendary;
}

/// Перевод карточки для текущего языка интерфейса; при английском — null.
MonsterRu? monsterRuFor(BuildContext context, Monster monster) {
  return Localizations.localeOf(context).languageCode == 'ru'
      ? monster.ru
      : null;
}

/// Части русского перевода бестиария (порядок не важен; id не повторяются).
const List<String> monsterRuParts = [
  'assets/data/srd_monsters_ru_part1.json',
  'assets/data/srd_monsters_ru_part2.json',
  'assets/data/srd_monsters_ru_part3.json',
  'assets/data/srd_monsters_ru_part4.json',
  'assets/data/srd_monsters_ru_part5.json',
  'assets/data/srd_monsters_ru_part6.json',
];

/// Словарь строк из JSON: числа в значениях приводятся к строке.
Map<String, String> _stringMap(Object? raw) {
  final map = raw as Map<dynamic, dynamic>? ?? const <dynamic, dynamic>{};
  return {for (final e in map.entries) '${e.key}': '${e.value}'};
}

/// Разбор JSON бестиария. Вынесен отдельно, чтобы выполнять в изоляте.
List<Monster> parseMonsters(
  String raw, [
  Map<String, MonsterRu> ru = const <String, MonsterRu>{},
]) {
  final list = jsonDecode(raw) as List<dynamic>;
  final monsters = <Monster>[];
  for (final item in list) {
    final json = item as Map<String, dynamic>;
    monsters.add(Monster.fromJson(json, ru: ru[json['id'] as String]));
  }
  return monsters;
}

/// Разбор русских частей: id → перевод.
Map<String, MonsterRu> parseMonstersRu(List<String> rawParts) {
  final result = <String, MonsterRu>{};
  for (final raw in rawParts) {
    final doc = jsonDecode(raw) as Map<String, dynamic>;
    for (final item in doc['monsters'] as List<dynamic>) {
      final m = item as Map<String, dynamic>;
      result[m['id'] as String] = MonsterRu.fromJson(m);
    }
  }
  return result;
}

/// Полный разбор в изоляте: первый элемент — srd_monsters.json, далее — части перевода.
List<Monster> parseBestiary(List<String> raws) {
  return parseMonsters(raws.first, parseMonstersRu(raws.sublist(1)));
}

/// Загрузка бестиария из ассетов с русским переводом (разбор — в отдельном изоляте).
Future<List<Monster>> loadBestiary(AssetBundle bundle) async {
  final raws = [
    await bundle.loadString('assets/data/srd_monsters.json'),
    for (final path in monsterRuParts) await bundle.loadString(path),
  ];
  return compute(parseBestiary, raws);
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

/// Название существа на языке интерфейса.
String monsterName(BuildContext context, Monster monster) {
  return tr(context, monster.nameRu, monster.name);
}

String sizeLabel(BuildContext context, String size) {
  return switch (size) {
    'Tiny' => tr(context, 'Крошечный', 'Tiny'),
    'Small' => tr(context, 'Маленький', 'Small'),
    'Medium' => tr(context, 'Средний', 'Medium'),
    'Large' => tr(context, 'Большой', 'Large'),
    'Huge' => tr(context, 'Огромный', 'Huge'),
    'Gargantuan' => tr(context, 'Громадный', 'Gargantuan'),
    _ => size,
  };
}

String typeLabel(BuildContext context, String type) {
  return switch (type) {
    'aberration' => tr(context, 'аберрация', 'aberration'),
    'beast' => tr(context, 'зверь', 'beast'),
    'celestial' => tr(context, 'небожитель', 'celestial'),
    'construct' => tr(context, 'конструкт', 'construct'),
    'dragon' => tr(context, 'дракон', 'dragon'),
    'elemental' => tr(context, 'элементаль', 'elemental'),
    'fey' => tr(context, 'фей', 'fey'),
    'fiend' => tr(context, 'исчадие', 'fiend'),
    'giant' => tr(context, 'великан', 'giant'),
    'humanoid' => tr(context, 'гуманоид', 'humanoid'),
    'monstrosity' => tr(context, 'чудовище', 'monstrosity'),
    'ooze' => tr(context, 'слизь', 'ooze'),
    'plant' => tr(context, 'растение', 'plant'),
    'undead' => tr(context, 'нежить', 'undead'),
    'swarm of Tiny beasts' => tr(
      context,
      'рой Крошечных зверей',
      'swarm of Tiny beasts',
    ),
    _ => type,
  };
}

String alignmentLabel(BuildContext context, String alignment) {
  return switch (alignment) {
    'unaligned' => tr(context, 'без мировоззрения', 'unaligned'),
    'any alignment' => tr(context, 'любое мировоззрение', 'any alignment'),
    'neutral' => tr(context, 'нейтральное', 'neutral'),
    'lawful good' => tr(context, 'законно-доброе', 'lawful good'),
    'lawful neutral' => tr(context, 'законно-нейтральное', 'lawful neutral'),
    'lawful evil' => tr(context, 'законно-злое', 'lawful evil'),
    'neutral good' => tr(context, 'нейтрально-доброе', 'neutral good'),
    'neutral evil' => tr(context, 'нейтрально-злое', 'neutral evil'),
    'chaotic good' => tr(context, 'хаотично-доброе', 'chaotic good'),
    'chaotic neutral' => tr(context, 'хаотично-нейтральное', 'chaotic neutral'),
    'chaotic evil' => tr(context, 'хаотично-злое', 'chaotic evil'),
    _ => alignment,
  };
}
