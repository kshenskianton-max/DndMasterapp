import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/engine.dart';
import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/screens/battle_pages.dart';

Combatant _c(String id, {int? init, int hp = 10, int max = 10}) => Combatant(
  id: id,
  name: id,
  maxHp: max,
  hp: hp,
  initiative: init,
);

void main() {
  group('порядок хода', () {
    test('по убыванию инициативы, без броска — в конце', () {
      final order = initiativeOrder([
        _c('a', init: 10),
        _c('b'),
        _c('c', init: 18),
        _c('d', init: 10),
      ]);
      expect(order.map((c) => c.id).toList(), ['c', 'a', 'd', 'b']);
    });

    test('переход хода и новый раунд', () {
      var battle = BattleState(
        round: 1,
        currentId: 'b',
        combatants: [_c('a', init: 15), _c('b', init: 10)],
      );
      var next = nextTurn(battle);
      expect(next.id, 'a');
      expect(next.wrapped, isTrue);

      battle = battle.copyWith(currentId: 'a');
      next = nextTurn(battle);
      expect(next.id, 'b');
      expect(next.wrapped, isFalse);
    });

    test('пустой бой не даёт хода', () {
      final next = nextTurn(const BattleState(round: 1));
      expect(next.id, isNull);
    });
  });

  group('HP и инициатива', () {
    test('HP не выходит за 0..максимум', () {
      expect(clampHp(-5, 10), 0);
      expect(clampHp(12, 10), 10);
      expect(clampHp(7, 10), 7);
    });

    test('бросок d20 с модификатором в пределах 1..20+mod', () {
      final random = math.Random(3);
      for (var i = 0; i < 200; i++) {
        final v = rollInitiative(random, 2);
        expect(v >= 3 && v <= 22, isTrue);
      }
    });
  });

  group('JSON боя', () {
    test('состояние боя и позиции переживают сохранение', () {
      final battle = BattleState(
        round: 2,
        currentId: 'a',
        cols: 12,
        rows: 9,
        cellFeet: 10,
        combatants: [
          const Combatant(
            id: 'a',
            name: 'Герой',
            maxHp: 20,
            hp: 14,
            isPlayer: true,
            initiative: 16,
            x: 3,
            y: 4,
          ),
        ],
      );
      final back = BattleState.fromJson(battle.toJson());
      expect(back.round, 2);
      expect(back.currentId, 'a');
      expect(back.cols, 12);
      expect(back.cellFeet, 10);
      final hero = back.combatants.single;
      expect(hero.isPlayer, isTrue);
      expect(hero.hp, 14);
      expect(hero.x, 3);
      expect(hero.onField, isTrue);
    });

    test('старый файл без боя читается', () {
      final campaign = Campaign.fromJson({
        'id': 'k',
        'name': 'Старая',
        'levelMode': 'xp',
        'createdAt': DateTime(2026).toIso8601String(),
      });
      expect(campaign.battle.started, isFalse);
      expect(campaign.battle.combatants, isEmpty);
    });
  });

  group('поле', () {
    test('расстояние по правилам 5e: диагональ как прямой шаг', () {
      expect(cellDistance(0, 0, 3, 3), 3);
      expect(cellDistance(0, 0, 4, 1), 4);
      expect(cellDistance(2, 2, 2, 2), 0);
    });
  });
}
