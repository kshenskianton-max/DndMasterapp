import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/store.dart';

void main() {
  test('записи по названию переходят на id; количества складываются', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open(await SharedPreferences.getInstance());
    store.createCampaign('Казна');
    store.addToTreasury(gold: 30, items: ['Potion of Healing']);
    store.addToTreasury(items: ['potion-of-healing']);
    store.addToTreasury(items: ['Potion of Healing']);
    final before = store.activeCampaign!;
    // Две записи: по названию и по id (третья добавка слилась с первой).
    expect(before.treasury.length, 2);
    final opsBefore = before.treasuryOps.length;

    store.canonicalizeTreasuryRefs({'Potion of Healing': 'potion-of-healing'});

    final after = store.activeCampaign!;
    expect(after.treasury.length, 1);
    expect(after.treasury.single.ref, 'potion-of-healing');
    expect(after.treasury.single.quantity, 3);
    expect(after.gold, 30);
    expect(after.treasuryOps.length, opsBefore);
  });
}
