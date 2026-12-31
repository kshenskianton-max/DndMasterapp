import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/bestiary.dart';
import 'package:dnd_master_assistant/encounter_presets.dart';
import 'package:dnd_master_assistant/items.dart';
import 'package:dnd_master_assistant/models.dart';

void main() {
  test('сюжетная доска сохраняет блоки и стрелки', () {
    final board = PlotBoard(
      blocks: const [
        PlotBlock(
          id: 'a',
          title: 'Знакомство',
          text: 'В таверне',
          x: 10,
          y: 20,
        ),
        PlotBlock(id: 'b', title: 'Погоня', text: '', x: 300, y: 40),
      ],
      links: const [PlotLink(id: 'l1', fromId: 'a', toId: 'b')],
    );
    final restored = PlotBoard.fromJson(board.toJson());
    expect(restored.blocks.length, 2);
    expect(restored.blocks.first.title, 'Знакомство');
    expect(restored.blocks.last.x, 300);
    expect(restored.links.single.toId, 'b');
  });

  test('заготовка энкаунтера сохраняет состав', () {
    final template = EncounterTemplate(
      id: 't1',
      name: 'Засада',
      notes: 'У дороги',
      entries: const [EncounterEntry(monsterId: 'goblin', count: 4)],
    );
    final restored = EncounterTemplate.fromJson(template.toJson());
    expect(restored.name, 'Засада');
    expect(restored.entries.single.count, 4);
  });

  test('старые данные без доски и заготовок открываются', () {
    final campaign = Campaign.fromJson({
      'id': 'c1',
      'name': 'Старая',
      'description': '',
      'levelMode': 'xp',
      'createdAt': DateTime(2026).toIso8601String(),
    });
    expect(campaign.plot.blocks, isEmpty);
    expect(campaign.templates, isEmpty);
  });

  test('язык по умолчанию русский, английский сохраняется', () {
    expect(AppData.fromJson({'campaigns': []}).language, 'ru');
    final en = AppData.fromJson({'campaigns': [], 'language': 'en'});
    expect(en.language, 'en');
    expect(en.toJson()['language'], 'en');
  });

  test('все существа встроенных заготовок есть в бестиарии', () {
    final ids = parseMonsters(
      File('assets/data/srd_monsters.json').readAsStringSync(),
    ).map((m) => m.id).toSet();
    expect(encounterPresets.length, 10);
    for (final preset in encounterPresets) {
      for (final entry in preset.entries) {
        expect(ids.contains(entry.monsterId), isTrue, reason: entry.monsterId);
      }
    }
  });

  test('справочник предметов загружается из SRD', () {
    final items = parseItems(
      File('assets/data/srd_items.json').readAsStringSync(),
    );
    expect(items.length, greaterThan(500));
    final club = items.firstWhere((i) => i.id == 'club');
    expect(club.damage, '1d4 Bludgeoning');
    expect(club.properties, contains('Лёгкое'));
    expect(items.where((i) => i.isMagic).isNotEmpty, isTrue);
    expect(club.nameRu, 'Дубина');
    expect(club.title(true), 'Дубина');
    expect(club.title(false), 'Club');
    expect(items.every((i) => (i.nameRu ?? '').isNotEmpty), isTrue);
    expect(items.every((i) => (i.descRu ?? []).isNotEmpty), isTrue);
    final flask = items.firstWhere((i) => i.id == 'holy-water-flask');
    expect(flask.descSource, 'palihov');
    expect(flask.body(true).first, startsWith('Святая вода.'));
    expect(flask.body(false), isEmpty);
  });
}
