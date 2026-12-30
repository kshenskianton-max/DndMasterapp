import 'models.dart';

/// Максимальный уровень персонажа по правилам D&D 5e 2014.
const int maxCharacterLevel = 20;

/// Таблица опыта PHB 2014. Индекс i — минимум XP для уровня i + 1.
const List<int> xpThresholds = [
  0,
  300,
  900,
  2700,
  6500,
  14000,
  23000,
  34000,
  48000,
  64000,
  85000,
  100000,
  120000,
  140000,
  165000,
  195000,
  225000,
  265000,
  305000,
  355000,
];

/// Бонус мастерства по уровню (PHB 2014).
int proficiencyBonusFor(int level) {
  if (level >= 17) return 6;
  if (level >= 13) return 5;
  if (level >= 9) return 4;
  if (level >= 5) return 3;
  return 2;
}

/// Уровень по накопленному опыту (с ограничением максимумом).
int levelForXp(int xp) {
  var level = 1;
  for (var i = 1; i < xpThresholds.length; i++) {
    if (xp >= xpThresholds[i]) level = i + 1;
  }
  return level;
}

/// Сколько XP осталось до следующего уровня; null на максимальном уровне.
int? xpToNextLevel(Character character) {
  if (character.level >= maxCharacterLevel) return null;
  final remaining = xpThresholds[character.level] - character.xp;
  return remaining < 0 ? 0 : remaining;
}

/// Прогресс внутри текущего уровня от 0.0 до 1.0.
double xpProgress(Character character) {
  if (character.level >= maxCharacterLevel) return 1.0;
  final from = xpThresholds[character.level - 1];
  final to = xpThresholds[character.level];
  final value = (character.xp - from) / (to - from);
  if (value < 0) return 0.0;
  if (value > 1) return 1.0;
  return value;
}

XpEntry _entry(int amount, String reason) {
  return XpEntry(
    id: newId(),
    amount: amount,
    reason: reason,
    at: DateTime.now(),
  );
}

/// Начисление (или списание, если amount < 0) опыта. В режиме XP уровень
/// пересчитывается автоматически, в режиме этапов — не меняется.
Character applyXp(
  Character character,
  int amount,
  String reason,
  LevelMode mode,
) {
  final sum = character.xp + amount;
  final xp = sum < 0 ? 0 : sum;
  final level = mode == LevelMode.xp ? levelForXp(xp) : character.level;
  return character.copyWith(
    xp: xp,
    level: level,
    xpLog: [...character.xpLog, _entry(amount, reason)],
  );
}

/// Ручная установка уровня (режим этапов). Значение ограничивается 1..20.
Character setLevel(Character character, int level, {String reason = ''}) {
  final clamped = level < 1
      ? 1
      : (level > maxCharacterLevel ? maxCharacterLevel : level);
  if (clamped == character.level) return character;
  return character.copyWith(
    level: clamped,
    xpLog: [...character.xpLog, _entry(0, reason)],
  );
}

/// Пересчёт уровня при переключении режима на XP.
Character recalcLevel(Character character, LevelMode mode) {
  if (mode != LevelMode.xp) return character;
  return character.copyWith(level: levelForXp(character.xp));
}

/// Фильтр заметок по тексту (название и содержимое) и категории.
List<Note> filterNotes(
  List<Note> notes, {
  String query = '',
  NoteCategory? category,
}) {
  final q = query.trim().toLowerCase();
  final result = [
    for (final note in notes)
      if ((category == null || note.category == category) &&
          (q.isEmpty ||
              note.title.toLowerCase().contains(q) ||
              note.body.toLowerCase().contains(q)))
        note,
  ];
  result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return result;
}

/// Сначала активные квесты, затем выполненные и проваленные; внутри — по имени.
List<Quest> sortQuests(List<Quest> quests) {
  final result = [...quests];
  result.sort((a, b) {
    final byStatus = a.status.index.compareTo(b.status.index);
    return byStatus != 0 ? byStatus : a.title.compareTo(b.title);
  });
  return result;
}
