import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/screens/quest_pages.dart';
import 'package:dnd_master_assistant/store.dart';

void main() {
  testWidgets('золото степперами не уходит в минус; подпись меняется', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open(await SharedPreferences.getInstance());
    store.createCampaign('Награды');
    store.addCharacter(
      const Character(id: 'a', name: 'A', classKey: 'fighter', level: 1, xp: 0),
    );
    const quest = Quest(
      id: 'q',
      title: 'Квест',
      description: '',
      location: '',
      kind: QuestKind.main,
      status: QuestStatus.active,
      steps: [],
      history: [],
      rewardXp: 0,
      rewardGold: 0,
      rewardItems: [],
      rewardsGranted: false,
      splitEqual: true,
      grantedXp: {},
    );
    store.saveQuest(quest);

    await tester.pumpWidget(
      MaterialApp(
        home: QuestEditPage(store: store, quest: quest),
      ),
    );
    await tester.pump();

    expect(find.text('XP is split evenly between characters'), findsOneWidget);

    // Золото 0: «−1» и «−10» неактивны.
    final minus1 = find.widgetWithText(OutlinedButton, '-1');
    expect(tester.widget<OutlinedButton>(minus1).onPressed, isNull);

    final plus10 = find.widgetWithText(OutlinedButton, '+10');
    await tester.ensureVisible(plus10);
    await tester.tap(plus10);
    await tester.pump();
    expect(find.text('10'), findsWidgets);
    await tester.tap(find.widgetWithText(OutlinedButton, '-10'));
    await tester.pump();
    expect(tester.widget<OutlinedButton>(minus1).onPressed, isNull);

    final split = find.widgetWithText(SwitchListTile, 'Split XP equally');
    await tester.ensureVisible(split);
    await tester.pump();
    await tester.tap(split);
    await tester.pump();
    expect(
      find.text('Off: each character gets the full amount'),
      findsOneWidget,
    );
  });
}
