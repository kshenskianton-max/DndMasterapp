import 'models.dart';

/// Встроенная библиотека заготовок: типичные группы существ из SRD 2014.
/// Состав подобран для быстрого старта, сложность не рассчитывается.
class EncounterPreset {
  const EncounterPreset({
    required this.id,
    required this.nameRu,
    required this.nameEn,
    required this.entries,
  });

  final String id;
  final String nameRu;
  final String nameEn;
  final List<EncounterEntry> entries;
}

const List<EncounterPreset> encounterPresets = [
  EncounterPreset(
    id: 'ambush-goblins',
    nameRu: 'Засада гоблинов',
    nameEn: 'Goblin ambush',
    entries: [
      EncounterEntry(monsterId: 'goblin', count: 4),
      EncounterEntry(monsterId: 'wolf', count: 1),
    ],
  ),
  EncounterPreset(
    id: 'bandit-gang',
    nameRu: 'Банда разбойников',
    nameEn: 'Bandit gang',
    entries: [
      EncounterEntry(monsterId: 'bandit', count: 4),
      EncounterEntry(monsterId: 'bandit-captain', count: 1),
    ],
  ),
  EncounterPreset(
    id: 'bugbear-den',
    nameRu: 'Логово бугбира',
    nameEn: 'Bugbear den',
    entries: [
      EncounterEntry(monsterId: 'bugbear', count: 1),
      EncounterEntry(monsterId: 'hobgoblin', count: 2),
    ],
  ),
  EncounterPreset(
    id: 'gnoll-pack',
    nameRu: 'Стая гноллов',
    nameEn: 'Gnoll pack',
    entries: [
      EncounterEntry(monsterId: 'gnoll', count: 4),
    ],
  ),
  EncounterPreset(
    id: 'giant-rats',
    nameRu: 'Рой гигантских крыс',
    nameEn: 'Giant rat swarm',
    entries: [
      EncounterEntry(monsterId: 'giant-rat', count: 6),
    ],
  ),
  EncounterPreset(
    id: 'crypt-undead',
    nameRu: 'Нежить в склепе',
    nameEn: 'Crypt undead',
    entries: [
      EncounterEntry(monsterId: 'skeleton', count: 3),
      EncounterEntry(monsterId: 'zombie', count: 2),
    ],
  ),
  EncounterPreset(
    id: 'cultists',
    nameRu: 'Культисты',
    nameEn: 'Cultists',
    entries: [
      EncounterEntry(monsterId: 'cultist', count: 4),
      EncounterEntry(monsterId: 'acolyte', count: 1),
    ],
  ),
  EncounterPreset(
    id: 'forest-predators',
    nameRu: 'Лесные хищники',
    nameEn: 'Forest predators',
    entries: [
      EncounterEntry(monsterId: 'brown-bear', count: 1),
      EncounterEntry(monsterId: 'dire-wolf', count: 2),
    ],
  ),
  EncounterPreset(
    id: 'spider-lair',
    nameRu: 'Логово пауков',
    nameEn: 'Spider lair',
    entries: [
      EncounterEntry(monsterId: 'giant-spider', count: 1),
      EncounterEntry(monsterId: 'giant-wolf-spider', count: 2),
    ],
  ),
  EncounterPreset(
    id: 'ogre-camp',
    nameRu: 'Лагерь огра',
    nameEn: 'Ogre camp',
    entries: [
      EncounterEntry(monsterId: 'ogre', count: 1),
      EncounterEntry(monsterId: 'orc', count: 3),
    ],
  ),
];
