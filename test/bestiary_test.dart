import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/bestiary.dart';

void main() {
  late List<Monster> monsters;

  setUpAll(() {
    final raw = File('assets/data/srd_monsters.json').readAsStringSync();
    monsters = parseMonsters(raw);
  });

  test('в бестиарий загружены все 334 существа SRD 2014', () {
    expect(monsters.length, 334);
    expect(monsters.any((m) => m.name == 'Aboleth'), isTrue);
  });

  test('категории ограничены пятью разделами', () {
    final categories = monsters.map((m) => m.category).toSet();
    expect(categories, {'humanoid', 'beast', 'undead', 'dragon', 'monster'});
  });

  test('карточка содержит ключевые боевые параметры', () {
    final goblin = monsters.firstWhere((m) => m.name == 'Goblin');
    expect(goblin.cr, 0.25);
    expect(goblin.abilities.length, 6);
    expect(goblin.ac, greaterThan(0));
    expect(goblin.hp, greaterThan(0));
  });

  test('дробные показатели опасности', () {
    expect(crLabel(0.125), '1/8');
    expect(crLabel(0.25), '1/4');
    expect(crLabel(0.5), '1/2');
    expect(crLabel(5), '5');
  });

  test('модификаторы характеристик', () {
    expect(abilityModifier(1), -5);
    expect(abilityModifier(8), -1);
    expect(abilityModifier(10), 0);
    expect(abilityModifier(11), 0);
    expect(abilityModifier(17), 3);
    expect(signed(0), '+0');
    expect(signed(-1), '-1');
  });
}
