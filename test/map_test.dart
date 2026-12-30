import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/screens/map_tab.dart';
import 'package:dnd_master_assistant/store.dart';

void main() {
  Future<AppStore> storeWithCampaign() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await AppStore.open(prefs);
    store.createCampaign('Карта');
    return store;
  }

  testWidgets('тап по клетке открывает создание метки', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final store = (await tester.runAsync(storeWithCampaign))!;

    await tester.pumpWidget(MaterialApp(home: MapTab(store: store)));
    await tester.pump();
    final origin = tester.getTopLeft(find.byType(InteractiveViewer));
    await tester.tapAt(origin + const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('New marker'), findsOneWidget);
  });

  testWidgets('режим перемещения группы меняет её клетку', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final store = (await tester.runAsync(storeWithCampaign))!;

    await tester.pumpWidget(MaterialApp(home: MapTab(store: store)));
    await tester.pump();
    await tester.tap(find.text('Move party'));
    await tester.pump();
    final origin = tester.getTopLeft(find.byType(InteractiveViewer));
    // Клетка (2, 1): пиксели 2 * 36 + 5 и 1 * 36 + 5.
    await tester.tapAt(origin + const Offset(77, 41));
    await tester.pump();

    final map = store.activeCampaign!.map;
    expect(map.partyX, 2.5);
    expect(map.partyY, 1.5);
  });
}
