import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/engine.dart';
import 'package:dnd_master_assistant/models.dart';

void main() {
  group('награды квеста', () {
    test('опыт делится поровну, остаток по одной единице', () {
      final shares = [
        for (var i = 0; i < 4; i++) partyXpShare(50, 4, i),
      ];
      expect(shares, [13, 13, 12, 12]);
      expect(shares.reduce((a, b) => a + b), 50);
    });

    test('пустая группа и нулевой опыт дают 0', () {
      expect(partyXpShare(100, 0, 0), 0);
      expect(partyXpShare(0, 3, 1), 0);
    });

    test('grantedXp и splitEqual переживают JSON', () {
      const quest = Quest(
        id: 'q',
        title: 'Тест',
        description: '',
        location: '',
        kind: QuestKind.main,
        status: QuestStatus.active,
        rewardXp: 50,
        rewardsGranted: true,
        splitEqual: false,
        grantedXp: {'a': 13, 'b': 12},
      );
      final back = Quest.fromJson(quest.toJson());
      expect(back.splitEqual, isFalse);
      expect(back.grantedXp, {'a': 13, 'b': 12});
    });

    test('старые квесты: делится поровну, без выданных долей', () {
      final quest = Quest.fromJson({
        'id': 'q',
        'title': 'Старый',
        'kind': 'main',
        'status': 'active',
      });
      expect(quest.splitEqual, isTrue);
      expect(quest.grantedXp, isEmpty);
    });
  });
}
