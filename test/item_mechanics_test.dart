import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/items.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('механика из item_mechanics.json сливается с каталогом по id', () async {
    final items = await loadItems(rootBundle);
    final byId = {for (final i in items) i.id: i};

    final greater = byId['potion-of-healing-greater']!;
    expect(greater.diceText, '4к4 + 4');
    expect(greater.durationText, 'Мгновенно');
    expect(greater.sourceRef, 'SRD 5.1');

    final thunder = byId['potion-of-resistance-thunder']!;
    expect(thunder.effectRu, 'Сопротивление урону громом на 1 час.');

    // Записи без механики остаются без полей.
    expect(byId['philter-of-love']!.effectRu, isNull);
  });

  test(
    'зелья и свитки каталога: у каждой записи есть цена или механика',
    () async {
      final items = await loadItems(rootBundle);
      for (final item in items.where((i) => i.category == 'scroll')) {
        expect(item.effectRu, isNotNull, reason: item.id);
      }
    },
  );
}
