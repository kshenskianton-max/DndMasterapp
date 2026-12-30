import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/engine.dart';
import 'package:dnd_master_assistant/models.dart';

Character _hero({int level = 1, int xp = 0}) =>
    Character(id: 'h', name: 'Test', classKey: 'fighter', level: level, xp: xp);

void main() {
  group('таблица опыта PHB 2014', () {
    test('пороги уровней', () {
      expect(levelForXp(0), 1);
      expect(levelForXp(299), 1);
      expect(levelForXp(300), 2);
      expect(levelForXp(6500), 5);
      expect(levelForXp(64000), 10);
      expect(levelForXp(100000), 12);
      expect(levelForXp(355000), 20);
      expect(levelForXp(354999), 19);
    });

    test('уровень ограничен 20', () {
      expect(levelForXp(355000), maxCharacterLevel);
    });

    test('опыт до следующего уровня', () {
      expect(xpToNextLevel(_hero(xp: 100)), 200);
      expect(xpToNextLevel(_hero(level: 20, xp: 355000)), isNull);
    });

    test('прогресс внутри уровня', () {
      expect(xpProgress(_hero(xp: 0)), 0.0);
      expect(xpProgress(_hero(xp: 150)), 0.5);
      expect(xpProgress(_hero(level: 20, xp: 355000)), 1.0);
    });
  });

  group('начисление опыта', () {
    test('в режиме XP уровень растёт автоматически', () {
      final hero = applyXp(_hero(), 900, 'Бой', LevelMode.xp);
      expect(hero.xp, 900);
      expect(hero.level, 3);
      expect(hero.xpLog.single.amount, 900);
    });

    test('опыт не уходит ниже нуля', () {
      final hero = applyXp(_hero(xp: 50), -200, 'Штраф', LevelMode.xp);
      expect(hero.xp, 0);
    });

    test('в режиме этапов уровень не меняется от опыта', () {
      final hero = applyXp(_hero(), 900, 'Бой', LevelMode.milestone);
      expect(hero.xp, 900);
      expect(hero.level, 1);
    });

    test('ручной уровень ограничен 1..20', () {
      expect(setLevel(_hero(), 0).level, 1);
      expect(setLevel(_hero(), 99).level, maxCharacterLevel);
      expect(setLevel(_hero(), 4, reason: 'Этап').level, 4);
    });

    test('пересчёт уровня при переходе на режим XP', () {
      final hero = recalcLevel(_hero(level: 1, xp: 2700), LevelMode.xp);
      expect(hero.level, 4);
    });
  });

  group('фильтры', () {
    final notes = [
      Note(
        id: '1',
        title: 'Трактирщик',
        body: 'Знает про туннели',
        category: NoteCategory.npc,
        updatedAt: DateTime(2026, 1, 1),
      ),
      Note(
        id: '2',
        title: 'Башня',
        body: 'Старая башня у реки',
        category: NoteCategory.place,
        updatedAt: DateTime(2026, 2, 1),
      ),
    ];

    test('поиск по названию и тексту', () {
      expect(filterNotes(notes, query: 'туннел').single.id, '1');
      expect(filterNotes(notes, query: 'БАШ').single.id, '2');
    });

    test('фильтр по категории', () {
      final result = filterNotes(notes, category: NoteCategory.place);
      expect(result.map((n) => n.id), ['2']);
    });

    test('сортировка: новые сверху', () {
      expect(filterNotes(notes).map((n) => n.id), ['2', '1']);
    });

    test('квесты: активные сверху', () {
      const done = Quest(
        id: 'a',
        title: 'Аа',
        description: '',
        location: '',
        kind: QuestKind.main,
        status: QuestStatus.completed,
      );
      const active = Quest(
        id: 'b',
        title: 'Яя',
        description: '',
        location: '',
        kind: QuestKind.side,
        status: QuestStatus.active,
      );
      expect(sortQuests([done, active]).map((q) => q.id), ['b', 'a']);
    });
  });
}
