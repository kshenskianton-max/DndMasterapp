import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/store.dart';

Future<AppStore> _storeWithParty() async {
  SharedPreferences.setMockInitialValues({});
  final store = await AppStore.open(await SharedPreferences.getInstance());
  store.createCampaign('Тест');
  for (final (id, xp) in [('a', 0), ('b', 0), ('c', 0)]) {
    store.addCharacter(
      Character(
        id: id,
        name: id,
        classKey: 'fighter',
        level: 1,
        xp: xp,
      ),
    );
  }
  store.saveQuest(
    const Quest(
      id: 'q',
      title: 'Квест',
      description: '',
      location: '',
      kind: QuestKind.side,
      status: QuestStatus.active,
      steps: [QuestStep(id: 's', title: 'Этап', rewardXp: 50)],
    ),
  );
  return store;
}

void main() {
  test('выполнение этапа делит опыт поровну и пишет журнал', () async {
    final store = await _storeWithParty();

    store.setStepDone('q', 's', true);

    final c = store.activeCampaign!;
    expect([for (final ch in c.characters) ch.xp], [17, 17, 16]);
    expect(c.quests.single.steps.single.done, isTrue);
    expect(c.log.any((e) => e.kind == LogKind.quest), isTrue);
  });

  test('отмена этапа откатывает опыт ровно начисленный', () async {
    final store = await _storeWithParty();

    store.setStepDone('q', 's', true);
    store.setStepDone('q', 's', false);

    final c = store.activeCampaign!;
    expect([for (final ch in c.characters) ch.xp], [0, 0, 0]);
    expect(c.quests.single.steps.single.done, isFalse);
    expect(c.quests.single.steps.single.grantedXp, isEmpty);
  });

  test('повторное выполнение не начисляет опыт дважды', () async {
    final store = await _storeWithParty();

    store.setStepDone('q', 's', true);
    store.setStepDone('q', 's', true);

    expect(store.activeCampaign!.characters.first.xp, 17);
  });

  test('этап без награды отмечается без опыта', () async {
    final store = await _storeWithParty();
    store.saveQuest(
      const Quest(
        id: 'q2',
        title: 'Без награды',
        description: '',
        location: '',
        kind: QuestKind.side,
        status: QuestStatus.active,
        steps: [QuestStep(id: 's2', title: 'Шаг')],
      ),
    );

    store.setStepDone('q2', 's2', true);

    expect(store.activeCampaign!.characters.every((c) => c.xp == 0), isTrue);
    expect(store.activeCampaign!.quests.last.steps.single.done, isTrue);
  });

  test('этап с наградой переживает JSON', () {
    const step = QuestStep(
      id: 's',
      title: 'Этап',
      done: true,
      rewardXp: 50,
      splitEqual: false,
      grantedXp: {'a': 25},
    );
    final back = QuestStep.fromJson(step.toJson());
    expect(back.rewardXp, 50);
    expect(back.splitEqual, isFalse);
    expect(back.grantedXp, {'a': 25});
  });
}
