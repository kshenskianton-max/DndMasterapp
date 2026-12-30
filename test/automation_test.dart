import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/bestiary.dart';
import 'package:dnd_master_assistant/engine.dart';
import 'package:dnd_master_assistant/items.dart';
import 'package:dnd_master_assistant/models.dart';

Monster _monster(String id, double cr, int xp) => Monster(
  id: id,
  name: id,
  nameRu: id,
  size: 'Medium',
  type: 'beast',
  category: 'monster',
  alignment: '',
  cr: cr,
  xp: xp,
  pb: 2,
  ac: 12,
  acType: '',
  hp: 10,
  hitDice: '',
  speed: const {},
  abilities: const [10, 10, 10, 10, 10, 10],
  proficiencies: const [],
  resistances: const [],
  immunities: const [],
  vulnerabilities: const [],
  conditionImmunities: const [],
  senses: const {},
  languages: '',
  traits: const [],
  actions: const [],
  legendary: const [],
);

SrdItem _magic(String name, String rarity) => SrdItem(
  id: name,
  name: name,
  kind: 'magic',
  category: 'wondrous',
  sub: '',
  rarity: rarity,
);

void main() {
  group('генератор боя', () {
    test('бюджет группы из 4 персонажей 3 уровня', () {
      final levels = [3, 3, 3, 3];
      expect(partyBudget(levels, EncounterDifficulty.easy), 300);
      expect(partyBudget(levels, EncounterDifficulty.medium), 600);
      expect(partyBudget(levels, EncounterDifficulty.hard), 900);
      expect(partyBudget(levels, EncounterDifficulty.deadly), 1600);
    });

    test('множитель за количество существ', () {
      expect(encounterMultiplier(1), 1);
      expect(encounterMultiplier(2), 1.5);
      expect(encounterMultiplier(6), 2);
      expect(encounterMultiplier(7), 2.5);
      expect(encounterMultiplier(11), 3);
      expect(encounterMultiplier(15), 4);
    });

    test('сложность по скорректированному опыту', () {
      expect(difficultyOf([3, 3, 3, 3], 350), EncounterDifficulty.easy);
      expect(difficultyOf([3, 3, 3, 3], 650), EncounterDifficulty.medium);
      expect(difficultyOf([3, 3, 3, 3], 1700), EncounterDifficulty.deadly);
      expect(difficultyOf([3, 3, 3, 3], 100), isNull);
    });

    test('встреча попадает в бюджет выбранной сложности', () {
      final pool = [
        _monster('a', 1, 200),
        _monster('b', 2, 450),
        _monster('c', 0.5, 100),
      ];
      final levels = [5, 5, 5, 5];
      for (final d in EncounterDifficulty.values) {
        final result = generateEncounter(
          pool: pool,
          levels: levels,
          difficulty: d,
          random: math.Random(7),
        );
        expect(result, isNotNull, reason: d.name);
        if (d != EncounterDifficulty.deadly) {
          expect(
            result!.adjustedXp >= partyBudget(levels, d),
            isTrue,
            reason: d.name,
          );
        }
      }
    });

    test('пустой список уровней не даёт встречи', () {
      expect(
        generateEncounter(
          pool: [_monster('a', 1, 200)],
          levels: const [],
          difficulty: EncounterDifficulty.easy,
          random: math.Random(1),
        ),
        isNull,
      );
    });
  });

  group('генератор добычи', () {
    test('уровень добычи по среднему уровню группы', () {
      expect(lootTierFor([1, 2, 3]), 1);
      expect(lootTierFor([5, 6, 7]), 2);
      expect(lootTierFor([11, 12, 13]), 3);
      expect(lootTierFor([17, 18, 19]), 4);
    });

    test('золото в диапазоне и предметы нужной редкости', () {
      final items = [
        _magic('Common Ring', 'Common'),
        _magic('Rare Sword', 'Rare'),
        _magic('Legend Orb', 'Legendary'),
      ];
      for (var seed = 0; seed < 50; seed++) {
        final roll = rollLoot(
          tier: 2,
          magicItems: items,
          random: math.Random(seed),
        );
        expect(roll.gold >= 150 && roll.gold <= 600, isTrue);
        for (final name in roll.items) {
          expect(name, 'Rare Sword');
        }
      }
    });
  });

  group('награды и журнал в JSON', () {
    test('квест сохраняет награды', () {
      const quest = Quest(
        id: 'q',
        title: 'Тест',
        description: '',
        location: '',
        kind: QuestKind.main,
        status: QuestStatus.active,
        rewardXp: 300,
        rewardGold: 50,
        rewardItems: ['Плащ'],
        rewardsGranted: true,
      );
      final back = Quest.fromJson(quest.toJson());
      expect(back.rewardXp, 300);
      expect(back.rewardGold, 50);
      expect(back.rewardItems, ['Плащ']);
      expect(back.rewardsGranted, isTrue);
    });

    test('старые данные без наград читаются', () {
      final quest = Quest.fromJson({
        'id': 'q',
        'title': 'Старый',
        'kind': 'main',
        'status': 'active',
      });
      expect(quest.rewardXp, 0);
      expect(quest.rewardItems, isEmpty);
      expect(quest.rewardsGranted, isFalse);
    });

    test('запись журнала переживает JSON', () {
      final entry = CampaignLogEntry(
        id: 'e',
        at: DateTime(2026, 12, 30, 10),
        kind: LogKind.loot,
        text: 'Золото',
      );
      final back = CampaignLogEntry.fromJson(entry.toJson());
      expect(back.kind, LogKind.loot);
      expect(back.text, 'Золото');
    });
  });
}
