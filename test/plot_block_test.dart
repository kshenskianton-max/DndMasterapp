import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/screens/campaign_tab.dart';
import 'package:dnd_master_assistant/screens/plot_pages.dart';
import 'package:dnd_master_assistant/store.dart';

Future<AppStore> _openStore(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
  return (await tester.runAsync(() => AppStore.open(prefs)))!;
}

void main() {
  test('название, описание и цвет блока переживают JSON', () {
    const block = PlotBlock(
      id: 'b',
      title: 'Совет в Теневом лесу',
      text: 'Первый абзац.\n\nВторой абзац.',
      x: 10,
      y: 20,
      color: 2,
      status: PlotStatus.current,
    );
    final back = PlotBlock.fromJson(block.toJson());
    expect(back.title, 'Совет в Теневом лесу');
    expect(back.text, 'Первый абзац.\n\nВторой абзац.');
    expect(back.color, 2);
    expect(back.status, PlotStatus.current);
    expect(back.x, 10);
    expect(back.y, 20);
  });

  testWidgets('меню блока сохраняет название и описание кнопкой «Сохранить»', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final store = await _openStore(tester);
    store.createCampaign('Тест');
    store.savePlot(
      const PlotBoard(
        blocks: [PlotBlock(id: 'b1', title: '', text: '', x: 0, y: 0)],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PlotBlockPage(store: store, blockId: 'b1'),
      ),
    );
    await tester.pump();
    await tester.enterText(
      find.byType(TextField).first,
      'Совет в Теневом лесу',
    );
    await tester.enterText(
      find.byType(TextField).at(1),
      'Первый абзац.\n\nВторой абзац.',
    );
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check));
    await tester.pump();

    final block = store.activeCampaign!.plot.blocks.single;
    expect(block.title, 'Совет в Теневом лесу');
    expect(block.text, 'Первый абзац.\n\nВторой абзац.');
  });

  testWidgets('главный экран показывает названия блоков в превью доски', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final store = await _openStore(tester);
    store.createCampaign('Тест');
    store.savePlot(
      const PlotBoard(
        blocks: [
          PlotBlock(id: 'b1', title: 'Совет', text: '', x: 0, y: 0),
          PlotBlock(id: 'b2', title: '', text: '', x: 300, y: 40),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CampaignTab(store: store)),
      ),
    );
    await tester.pump();

    final shown = [
      for (final w in tester.widgetList<Text>(find.byType(Text))) w.data ?? '',
    ];
    expect(find.text('Совет'), findsOneWidget, reason: shown.join(' | '));
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data == 'Без названия' || w.data == 'Untitled'),
      ),
      findsOneWidget,
      reason: shown.join(' | '),
    );
  });
}
