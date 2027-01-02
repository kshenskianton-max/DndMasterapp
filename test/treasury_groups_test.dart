import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/items.dart';
import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/screens/treasury_section.dart';

SrdItem _item(String id, String category) => SrdItem(
  id: id,
  name: id,
  kind: 'magic',
  category: category,
  sub: '',
);

void main() {
  test('B6.1: пустые группы не показываются, порядок как в промте', () {
    final byName = {
      for (final i in [
        _item('potion-x', 'potion'),
        _item('scroll-x', 'scroll'),
        _item('ammo-x', 'ammunition'),
      ])
        i.id: i,
    };
    final groups = treasuryGroupsPresent(
      const [
        TreasuryItem(ref: 'ammo-x', quantity: 20),
        TreasuryItem(ref: 'potion-x'),
        TreasuryItem(ref: 'scroll-x'),
      ],
      byName,
    );
    expect(groups, [
      TreasuryGroup.potions,
      TreasuryGroup.scrolls,
      TreasuryGroup.consumables,
    ]);
    expect(groups.contains(TreasuryGroup.treasures), isFalse);
    expect(treasuryGroupsPresent(const [], byName), isEmpty);
  });

  test('восемь групп по промту 06 в порядке показа', () {
    expect(TreasuryGroup.values.map((g) => g.name).toList(), [
      'potions',
      'scrolls',
      'magic',
      'weapons',
      'armor',
      'consumables',
      'treasures',
      'other',
    ]);
  });
}
