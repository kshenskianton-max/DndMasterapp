import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/screens/note_pages.dart';
import 'package:dnd_master_assistant/store.dart';

void main() {
  testWidgets('новая заметка сразу появляется в списке', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    SharedPreferences.setMockInitialValues({});
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
    final store = (await tester.runAsync(() => AppStore.open(prefs)))!;
    store.createCampaign('Заметки');

    await tester.pumpWidget(MaterialApp(home: NotesPage(store: store)));
    await tester.pump();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(find.widgetWithText(TextField, 'Название'), 'Трактирщик');
    await tester.tap(find.byIcon(Icons.check));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Трактирщик'), findsOneWidget);
    expect(find.text('Заметок нет'), findsNothing);
  });
}
