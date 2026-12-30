import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/store.dart';

void main() {
  test('кампания создаётся и становится активной', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open(await SharedPreferences.getInstance());

    store.createCampaign('Проклятая шахта');

    expect(store.campaigns.length, 1);
    expect(store.activeCampaign?.name, 'Проклятая шахта');
  });

  test('опыт группы начисляется всем персонажам', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open(await SharedPreferences.getInstance());
    store.createCampaign('Тест');
    store.addCharacter(
      const Character(
        id: 'a',
        name: 'Алиса',
        classKey: 'wizard',
        level: 1,
        xp: 0,
      ),
    );
    store.addCharacter(
      const Character(
        id: 'b',
        name: 'Борис',
        classKey: 'cleric',
        level: 1,
        xp: 0,
      ),
    );

    store.applyXpToGroup(300, 'Победа');

    final chars = store.activeCampaign!.characters;
    expect(chars.every((c) => c.xp == 300 && c.level == 2), isTrue);
    expect(chars.every((c) => c.xpLog.length == 1), isTrue);
  });

  test('данные сохраняются и восстанавливаются', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = await AppStore.open(prefs);
    first.createCampaign('Сохранённая');
    first.setTheme(AppThemeMode.neutralLight);
    first.saveNote(
      Note(
        id: 'n1',
        title: 'Заметка',
        body: 'Текст',
        category: NoteCategory.plot,
        updatedAt: DateTime(2026, 3, 3),
      ),
    );

    final second = await AppStore.open(prefs);

    expect(second.activeCampaign?.name, 'Сохранённая');
    expect(second.theme, AppThemeMode.neutralLight);
    expect(second.activeCampaign?.notes.single.title, 'Заметка');
  });

  test('удаление активной кампании переключает на оставшуюся', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open(await SharedPreferences.getInstance());
    final first = store.createCampaign('Первая');
    store.createCampaign('Вторая');

    store.deleteCampaign(first);

    expect(store.campaigns.length, 1);
    expect(store.activeCampaign?.name, 'Вторая');
  });

  test('повреждённые данные не теряются', () async {
    SharedPreferences.setMockInitialValues({AppStore.storageKey: '{не json'});
    final prefs = await SharedPreferences.getInstance();

    final store = await AppStore.open(prefs);

    expect(store.campaigns, isEmpty);
    expect(prefs.getString('${AppStore.storageKey}.broken'), '{не json');
  });

  test('карта с метками и положением группы сохраняется', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await AppStore.open(prefs);
    store.createCampaign('Карта');
    store.updateMap(
      const CampaignMap(
        kmPerCell: 5,
        partyX: 3.5,
        partyY: 2.5,
        markers: [
          MapMarker(
            id: 'm1',
            name: 'Старый колодец',
            kind: MarkerKind.dungeon,
            x: 10.5,
            y: 4.5,
            distanceKm: 12.5,
          ),
        ],
      ),
    );

    final reloaded = await AppStore.open(prefs);
    final map = reloaded.activeCampaign!.map;

    expect(map.kmPerCell, 5);
    expect(map.partyX, 3.5);
    expect(map.markers.single.name, 'Старый колодец');
    expect(map.markers.single.kind, MarkerKind.dungeon);
    expect(map.markers.single.distanceKm, 12.5);
  });
}
