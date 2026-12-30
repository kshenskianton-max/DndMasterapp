import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd_master_assistant/models.dart';
import 'package:dnd_master_assistant/screens/discover_pages.dart';
import 'package:dnd_master_assistant/store.dart';

void main() {
  group('поиск', () {
    test('регистр не важен, ё равна е', () {
      expect(matchesQuery('Ёжик-Огр', 'ежик'), isTrue);
      expect(matchesQuery('Анхег', 'АНХ'), isTrue);
      expect(matchesQuery('Анхег', 'дракон'), isFalse);
    });

    test('пустой запрос ничего не находит', () {
      expect(matchesQuery('Анхег', '   '), isFalse);
    });
  });

  group('данные приложения', () {
    test('избранное, недавние и размер текста переживают JSON', () {
      final data = AppData.empty().copyWith(
        favorites: ['m:ankheg'],
        recent: ['i:club'],
        textScale: 'large',
      );
      final back = AppData.fromJson(data.toJson());
      expect(back.favorites, ['m:ankheg']);
      expect(back.recent, ['i:club']);
      expect(back.textScale, 'large');
    });

    test('старые данные получают значения по умолчанию', () {
      final back = AppData.fromJson({
        'schemaVersion': 1,
        'campaigns': [],
        'theme': 'dark',
      });
      expect(back.favorites, isEmpty);
      expect(back.textScale, 'normal');
    });
  });

  group('магазин', () {
    test(
      'избранное переключается, недавние не повторяются и ограничены',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = await AppStore.open(
          await SharedPreferences.getInstance(),
        );
        store.toggleFavorite('m:ankheg');
        expect(store.isFavorite('m:ankheg'), isTrue);
        store.toggleFavorite('m:ankheg');
        expect(store.isFavorite('m:ankheg'), isFalse);

        for (var i = 0; i < 25; i++) {
          store.addRecent('i:item$i');
        }
        store.addRecent('i:item3');
        expect(store.recent.length, 20);
        expect(store.recent.first, 'i:item3');
        expect(store.recent.where((k) => k == 'i:item3').length, 1);
      },
    );

    test('резервная копия восстанавливает кампании', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.open(await SharedPreferences.getInstance());
      store.createCampaign('Шахта');
      final backup = store.exportBackup();

      store.createCampaign('Лишняя');
      expect(store.campaigns.length, 2);

      expect(store.importBackup(backup), isTrue);
      expect(store.campaigns.length, 1);
      expect(store.activeCampaign?.name, 'Шахта');
    });

    test('испорченная копия не меняет данные', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.open(await SharedPreferences.getInstance());
      store.createCampaign('Остаётся');
      expect(store.importBackup('не json'), isFalse);
      expect(store.activeCampaign?.name, 'Остаётся');
    });

    test('размер текста принимает только известные значения', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.open(await SharedPreferences.getInstance());
      store.setTextScale('xlarge');
      expect(store.textScale, 'xlarge');
      store.setTextScale('huge');
      expect(store.textScale, 'normal');
    });
  });
}
