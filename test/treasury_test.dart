import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/store.dart';

Future<AppStore> _store() async {
  SharedPreferences.setMockInitialValues({});
  final store = await AppStore.open(await SharedPreferences.getInstance());
  store.createCampaign('Казна');
  store.addCharacter(
    const Character(id: 'a', name: 'A', classKey: 'fighter', level: 1, xp: 0),
  );
  return store;
}

void main() {
  test('старый формат loot мигрирует слиянием одинаковых названий', () {
    final campaign = Campaign.fromJson({
      'id': 'c',
      'name': 'Старая',
      'createdAt': DateTime(2026).toIso8601String(),
      'loot': [
        'Potion of Healing',
        'Lantern of Revealing',
        'Potion of Healing',
      ],
    });
    expect(campaign.treasury.length, 2);
    expect(campaign.treasury.first.ref, 'Potion of Healing');
    expect(campaign.treasury.first.quantity, 2);
  });

  test('слияние позиций суммирует количества и отбрасывает нулевые', () {
    final merged = mergeTreasury(const [
      TreasuryItem(ref: 'x', quantity: 2),
      TreasuryItem(ref: 'y', quantity: 0),
      TreasuryItem(ref: 'x'),
    ]);
    expect(merged.single.ref, 'x');
    expect(merged.single.quantity, 3);
  });

  test('золото не уходит в минус: отказ без изменений', () async {
    final store = await _store();
    store.addToTreasury(gold: 114);

    expect(store.adjustGold(-115), isFalse);
    expect(store.activeCampaign!.gold, 114);

    expect(store.adjustGold(-10), isTrue);
    expect(store.activeCampaign!.gold, 104);
  });

  test('предмет добавляется слиянием и удаляется полностью', () async {
    final store = await _store();
    store.addToTreasury(items: ['Potion of Healing']);
    store.addToTreasury(items: ['Potion of Healing']);
    expect(store.treasuryQuantity('Potion of Healing'), 2);

    store.setTreasuryQuantity('Potion of Healing', 0);
    expect(store.treasuryQuantity('Potion of Healing'), 0);
    expect(store.activeCampaign!.treasury, isEmpty);
  });

  test('награда сливает предметы, отмена снимает по единице', () async {
    final store = await _store();
    store.addToTreasury(items: ['Potion of Healing']);
    store.saveQuest(
      const Quest(
        id: 'q',
        title: 'Квест',
        description: '',
        location: '',
        kind: QuestKind.side,
        status: QuestStatus.active,
        rewardGold: 50,
        rewardItems: ['Potion of Healing', 'Potion of Healing'],
      ),
    );
    final quest = store.activeCampaign!.quests.single;

    store.grantQuestRewards(quest, questTitle: quest.title);
    expect(store.treasuryQuantity('Potion of Healing'), 3);
    expect(store.activeCampaign!.gold, 50);

    store.revertQuestRewards(store.activeCampaign!.quests.single);
    expect(store.treasuryQuantity('Potion of Healing'), 1);
    expect(store.activeCampaign!.gold, 0);
  });

  test('казна переживает JSON в новом формате', () {
    final campaign = Campaign(
      id: 'c',
      name: 'Казна',
      description: '',
      levelMode: LevelMode.xp,
      createdAt: DateTime(2026),
      treasury: [TreasuryItem(ref: 'Lantern of Revealing', quantity: 2)],
    );
    final back = Campaign.fromJson(campaign.toJson());
    expect(back.treasury.single.quantity, 2);
  });
}
