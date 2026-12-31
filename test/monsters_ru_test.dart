import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Object readJson(String path) {
  return jsonDecode(File(path).readAsStringSync());
}

// CR в русском файле — дробь текстом («1/4»), в srd_monsters.json — число.
String crText(num cr) {
  if (cr == 0.125) return '1/8';
  if (cr == 0.25) return '1/4';
  if (cr == 0.5) return '1/2';
  return cr.toInt().toString();
}

void main() {
  final ru = readJson('assets/data/srd_monsters_ru_part1.json') as Map;
  final ru2 = readJson('assets/data/srd_monsters_ru_part2.json') as Map;
  final ru3 = readJson('assets/data/srd_monsters_ru_part3.json') as Map;
  final ru4 = readJson('assets/data/srd_monsters_ru_part4.json') as Map;
  final ru5 = readJson('assets/data/srd_monsters_ru_part5.json') as Map;
  final ru6 = readJson('assets/data/srd_monsters_ru_part6.json') as Map;
  final list = readJson('assets/data/srd_monsters.json') as List;
  final en = <String, Map>{};
  for (final m in list) {
    en[m['id'] as String] = m as Map;
  }
  final monsters = [
    ...(ru['monsters'] as List).cast<Map>(),
    ...(ru2['monsters'] as List).cast<Map>(),
    ...(ru3['monsters'] as List).cast<Map>(),
    ...(ru4['monsters'] as List).cast<Map>(),
    ...(ru5['monsters'] as List).cast<Map>(),
    ...(ru6['monsters'] as List).cast<Map>(),
  ];

  test('каждое существо есть в srd_monsters.json', () {
    for (final m in monsters) {
      expect(en.containsKey(m['id']), isTrue, reason: '${m['id']}');
    }
  });

  test('AC, HP, CR и XP совпадают с английскими данными', () {
    for (final m in monsters) {
      final e = en[m['id']]!;
      final id = m['id'];
      expect(m['ac'], e['ac'], reason: '$id AC');
      expect(m['hp'], e['hp'], reason: '$id HP');
      expect(m['cr'], crText(e['cr'] as num), reason: '$id CR');
      expect(m['xp'], e['xp'], reason: '$id XP');
    }
  });

  test('у каждого существа есть русское название и тип', () {
    for (final m in monsters) {
      expect(m['nameRu'], isNotEmpty, reason: '${m['id']}');
      expect(m['typeRu'], isNotEmpty, reason: '${m['id']}');
    }
  });

  test('каждое из 334 существ SRD есть в русских файлах', () {
    final present = monsters.map((m) => m['id']).toSet();
    expect(present.length, monsters.length, reason: 'дубликаты id');
    expect(present.length, 334);
    expect(present, en.keys.toSet());
  });

  test('стартовые 18 существ есть в русских файлах', () {
    final present = monsters.map((m) => m['id']).toSet();
    expect(present.length, monsters.length, reason: 'дубликаты id');
    final starters = (ru['_meta']['missing'] as List).cast<String>();
    expect(starters, isNotEmpty);
    for (final id in starters) {
      expect(present.contains(id), isTrue, reason: id);
    }
  });
}
