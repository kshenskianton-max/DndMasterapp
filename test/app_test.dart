import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dnd_master_assistant/app.dart';

void main() {
  testWidgets('shows English title for en locale', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const DndMasterApp());

    expect(find.text('D&D 5e DM Assistant'), findsOneWidget);
  });

  testWidgets('shows Russian title for ru locale', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const DndMasterApp());

    expect(find.text('Помощник Мастера D&D 5e'), findsOneWidget);
  });
}
