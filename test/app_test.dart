import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/app.dart';
import 'package:dnd_master_assistant/store.dart';

Future<AppStore> _emptyStore() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return AppStore.open(prefs);
}

void main() {
  testWidgets('shows English title and five sections', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final store = await tester.runAsync(_emptyStore);

    await tester.pumpWidget(DndMasterApp(store: store!));
    await tester.pumpAndSettle();

    expect(find.text('Campaigns'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Create your first campaign'), findsOneWidget);
  });

  testWidgets('shows Russian navigation for ru locale', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final store = await tester.runAsync(_emptyStore);

    await tester.pumpWidget(DndMasterApp(store: store!));
    await tester.pumpAndSettle();

    expect(find.text('Кампания'), findsOneWidget);
    expect(find.text('Библиотека'), findsOneWidget);
  });
}
