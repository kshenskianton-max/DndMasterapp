/// Классы персонажей PHB 2014 (ключ, название RU, название EN).
class DndClassInfo {
  const DndClassInfo(this.key, this.ru, this.en);

  final String key;
  final String ru;
  final String en;
}

const List<DndClassInfo> dndClasses = [
  DndClassInfo('barbarian', 'Варвар', 'Barbarian'),
  DndClassInfo('bard', 'Бард', 'Bard'),
  DndClassInfo('cleric', 'Жрец', 'Cleric'),
  DndClassInfo('druid', 'Друид', 'Druid'),
  DndClassInfo('fighter', 'Воин', 'Fighter'),
  DndClassInfo('monk', 'Монах', 'Monk'),
  DndClassInfo('paladin', 'Паладин', 'Paladin'),
  DndClassInfo('ranger', 'Следопыт', 'Ranger'),
  DndClassInfo('rogue', 'Плут', 'Rogue'),
  DndClassInfo('sorcerer', 'Чародей', 'Sorcerer'),
  DndClassInfo('warlock', 'Колдун', 'Warlock'),
  DndClassInfo('wizard', 'Волшебник', 'Wizard'),
];
