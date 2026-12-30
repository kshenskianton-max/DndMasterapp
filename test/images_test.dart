import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/models.dart';

void main() {
  test('картинка карты сохраняется и читается', () {
    const map = CampaignMap(imageRef: '123.jpg');
    final back = CampaignMap.fromJson(map.toJson());
    expect(back.imageRef, '123.jpg');
  });

  test('картинка карты снимается через clearImage', () {
    const map = CampaignMap(imageRef: '123.jpg');
    expect(map.copyWith(clearImage: true).imageRef, isNull);
    expect(map.copyWith(kmPerCell: 2).imageRef, '123.jpg');
  });

  test('фон поля боя сохраняется и снимается', () {
    const battle = BattleState(backgroundRef: 'data:image/jpeg;base64,AAAA');
    final back = BattleState.fromJson(battle.toJson());
    expect(back.backgroundRef, 'data:image/jpeg;base64,AAAA');
    expect(battle.copyWith(clearBackground: true).backgroundRef, isNull);
  });

  test('старые данные без картинок читаются', () {
    final map = CampaignMap.fromJson({'kmPerCell': 1});
    expect(map.imageRef, isNull);
    final battle = BattleState.fromJson({'round': 0});
    expect(battle.backgroundRef, isNull);
  });
}
