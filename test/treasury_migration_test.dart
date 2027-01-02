import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/store.dart';

/// Синтетическая legacy-копия: prompts/data/user_backup.json (см. README там).
String _legacyRaw() =>
    File('prompts/data/user_backup.json').readAsStringSync();

void main() {
  test('legacy-копия мигрирует: золото, казна слиянием, квест', () async {
    final raw = _legacyRaw();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    json.remove('_synthetic');
    SharedPreferences.setMockInitialValues({
      AppStore.storageKey: jsonEncode(json),
    });
    final store = await AppStore.open(await SharedPreferences.getInstance());

    final c = store.activeCampaign!;
    expect(c.gold, 114);
    expect(c.treasury.map((t) => t.ref).toList(), [
      'Lantern of Revealing',
      'Potion of Thunder Resistance',
    ]);
    expect(c.treasury.every((t) => t.quantity == 1), isTrue);
    expect(c.quests.single.rewardGold, 40);
  });

  test('повторный импорт того же бэкапа не меняет данные', () async {
    final raw = _legacyRaw();
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open(await SharedPreferences.getInstance());

    expect(store.importBackup(raw), isTrue);
    final first = store.exportBackup();
    expect(store.importBackup(raw), isTrue);
    expect(store.exportBackup(), first);
    expect(store.activeCampaign!.gold, 114);
  });
}
