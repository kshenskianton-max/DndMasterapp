import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd_master_assistant/items.dart';
import 'package:dnd_master_assistant/screens/item_picker.dart';

const _potion = SrdItem(
  id: 'potion-of-healing',
  name: 'Potion of Healing',
  kind: 'magic',
  category: 'potion',
  sub: '',
  nameRu: 'Зелье лечения',
  cost: '50 gp',
);

const _lantern = SrdItem(
  id: 'lantern-of-revealing',
  name: 'Lantern of Revealing',
  kind: 'magic',
  category: 'wondrous-items',
  sub: '',
  nameRu: 'Фонарь выявления',
);

void main() {
  testWidgets('выбор из каталога: категория, количество, подтверждение', (
    tester,
  ) async {
    Map<SrdItem, int>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showCatalogPicker(
                  context,
                  items: const [_potion, _lantern],
                  confirmLabel: 'Add',
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Potion of Healing'), findsOneWidget);
    expect(find.text('Lantern of Revealing'), findsOneWidget);

    // Категория «Зелья» скрывает фонарь.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Potions'));
    await tester.pumpAndSettle();
    expect(find.text('Lantern of Revealing'), findsNothing);
    expect(find.text('Potion of Healing'), findsOneWidget);

    // Добавить, затем увеличить количество.
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pump();
    expect(find.text('Selected items: 1'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.length, 1);
    expect(result!.values.single, 2);
    expect(result!.keys.single.id, 'potion-of-healing');
  });
}
