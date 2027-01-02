import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/items.dart';
import 'package:dnd_master_assistant/screens/treasury_section.dart';

SrdItem _item(String? cost, {String category = 'potion'}) => SrdItem(
  id: 'x',
  name: 'X',
  kind: 'magic',
  category: category,
  sub: '',
  cost: cost,
);

void main() {
  test('цена в зм из поля cost каталога', () {
    expect(_item('50 gp').priceGp, 50);
    expect(_item('5 sp').priceGp, closeTo(0.5, 1e-9));
    expect(_item('2 pp').priceGp, 20);
    expect(_item(null).priceGp, isNull);
  });

  test('продажа: половина цены каталога целыми зм', () {
    expect(sellPriceGp(_item('50 gp')), 25);
    expect(sellPriceGp(_item('100 gp')), 50);
    expect(sellPriceGp(_item('2 pp')), 10);
    expect(sellPriceGp(_item('1 ep')), isNull); // 0.25 зм — меньше 1 зм
    expect(sellPriceGp(_item('5 sp')), isNull);
    expect(sellPriceGp(_item(null)), isNull);
  });

  test('расходуемые: зелья и свитки, не оружие', () {
    expect(isConsumable(_item('50 gp')), isTrue);
    expect(isConsumable(_item('50 gp', category: 'scroll')), isTrue);
    expect(isConsumable(_item('50 gp', category: 'weapon')), isFalse);
  });
}
