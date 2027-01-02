import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/models.dart';

void main() {
  test('лента боя хранит две последние строки', () {
    final battle = const BattleState().withLog('a').withLog('b').withLog('c');
    expect(battle.log, ['b', 'c']);
  });

  test('источник из блока и лента сохраняются в JSON', () {
    final battle = const BattleState(
      sourceTitle: 'Замок',
    ).withLog('Состав из блока: 2');
    final back = BattleState.fromJson(battle.toJson());
    expect(back.sourceTitle, 'Замок');
    expect(back.log, ['Состав из блока: 2']);
  });

  test('старые данные без источника и ленты читаются', () {
    final battle = BattleState.fromJson({'round': 0});
    expect(battle.sourceTitle, isNull);
    expect(battle.log, isEmpty);
  });
}
