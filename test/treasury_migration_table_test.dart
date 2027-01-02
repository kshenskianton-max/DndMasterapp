import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/store.dart';

/// B7.1: таблица «до/после» из docs/migration_report.md проверяется здесь.
/// «До» — чтение legacy-файла; «после» — результат AppStore.open.
void main() {
  test('миграция legacy-копии: таблица до/после совпадает с отчётом', () async {
    final json = jsonDecode(
      File('prompts/data/user_backup.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    json.remove('_synthetic');
    final before = (json['campaigns'] as List).single as Map<String, dynamic>;

    // «До»
    expect(before['gold'], 114);
    expect((before['loot'] as List).length, 2);
    expect(
      ((before['quests'] as List).single as Map)['rewardItems'],
      hasLength(2),
    );
    expect((before['log'] as List).length, 1);

    SharedPreferences.setMockInitialValues({
      AppStore.storageKey: jsonEncode(json),
    });
    final store = await AppStore.open(await SharedPreferences.getInstance());
    final after = store.activeCampaign!;

    // «После»
    expect(after.gold, 114); // золото не меняется
    expect(after.treasury.length, 2); // loot → слияние по названию
    expect(after.treasury.fold<int>(0, (s, t) => s + t.quantity), 2);
    expect(
      after.quests.single.rewardItems.length,
      2,
    ); // наградные строки сохранены
    expect(after.quests.single.rewardGold, 40);
    expect(after.log.length, 1); // история не переписана (B7.4)
    expect(after.log.single.text, before['log'][0]['text']);
    expect(after.treasuryOps, isEmpty); // миграция не создаёт операций
  });
}
