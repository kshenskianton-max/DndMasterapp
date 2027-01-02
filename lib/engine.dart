import 'dart:math' as math;

import 'bestiary.dart';
import 'items.dart';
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
/// Доля опыта одного персонажа при делении поровну. Остаток делится
/// по одной единице между первыми персонажами (50 на 4 → 13, 13, 12, 12).
int partyXpShare(int total, int members, int index) {
  if (members <= 0 || total <= 0) return 0;
  final base = total ~/ members;
  final rest = total % members;
  return base + (index < rest ? 1 : 0);
}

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

// ---- Генератор боя (DMG 2014) ----

/// Сложность встречи.
enum EncounterDifficulty { easy, medium, hard, deadly }

/// Пороги опыта по уровню персонажа: лёгкая, средняя, трудная, смертельная.
const List<List<int>> encounterThresholds = [
  [25, 50, 75, 100],
  [50, 100, 150, 200],
  [75, 150, 225, 400],
  [125, 250, 375, 500],
  [250, 500, 750, 1100],
  [300, 600, 900, 1400],
  [350, 750, 1100, 1700],
  [450, 900, 1400, 2100],
  [550, 1100, 1600, 2400],
  [600, 1200, 1900, 2800],
  [800, 1600, 2400, 3600],
  [1000, 2000, 3000, 4500],
  [1100, 2200, 3400, 5100],
  [1250, 2500, 3800, 5700],
  [1400, 2800, 4300, 6400],
  [1600, 3200, 4800, 7200],
  [2000, 3900, 5900, 8800],
  [2100, 4200, 6300, 9500],
  [2400, 4900, 7300, 10900],
  [2800, 5700, 8500, 12700],
];

/// Бюджет опыта группы для сложности.
int partyBudget(List<int> levels, EncounterDifficulty difficulty) {
  var sum = 0;
  for (final level in levels) {
    sum += encounterThresholds[level.clamp(1, 20) - 1][difficulty.index];
  }
  return sum;
}

/// Множитель опыта за количество существ (DMG 2014).
double encounterMultiplier(int count) {
  if (count <= 1) return 1;
  if (count == 2) return 1.5;
  if (count <= 6) return 2;
  if (count <= 10) return 2.5;
  if (count <= 14) return 3;
  return 4;
}

/// Сложность по скорректированному опыту. Null — ниже лёгкой.
EncounterDifficulty? difficultyOf(List<int> levels, double adjustedXp) {
  EncounterDifficulty? result;
  for (final d in EncounterDifficulty.values) {
    if (adjustedXp >= partyBudget(levels, d)) result = d;
  }
  return result;
}

/// Результат генератора: состав, опыт и сложность.
class GeneratedEncounter {
  const GeneratedEncounter({
    required this.entries,
    required this.rawXp,
    required this.adjustedXp,
  });

  final List<EncounterEntry> entries;
  final int rawXp;
  final double adjustedXp;
}

/// Подбирает случайную встречу нужной сложности из [pool].
/// Существа ограничены CR, чтобы не выходить далеко за уровень группы.
GeneratedEncounter? generateEncounter({
  required List<Monster> pool,
  required List<int> levels,
  required EncounterDifficulty difficulty,
  required math.Random random,
  int attempts = 400,
}) {
  if (levels.isEmpty) return null;
  final average = levels.reduce((a, b) => a + b) / levels.length;
  final maxCr = math.max(1.0, average * 1.5);
  final candidates = [
    for (final m in pool)
      if (m.cr <= maxCr && m.xp > 0) m,
  ];
  if (candidates.isEmpty) return null;
  final low = partyBudget(levels, difficulty).toDouble();
  final high = difficulty == EncounterDifficulty.deadly
      ? low * 1.3
      : partyBudget(
          levels,
          EncounterDifficulty.values[difficulty.index + 1],
        ).toDouble();
  final target = (low + high) / 2;

  GeneratedEncounter? best;
  var bestGap = double.infinity;
  for (var attempt = 0; attempt < attempts; attempt++) {
    final kinds = math.min(1 + random.nextInt(3), candidates.length);
    final chosen = <Monster>{};
    while (chosen.length < kinds) {
      chosen.add(candidates[random.nextInt(candidates.length)]);
    }
    final counts = {for (final m in chosen) m: 1 + random.nextInt(4)};
    final total = counts.values.fold(0, (sum, c) => sum + c);
    var raw = 0;
    for (final entry in counts.entries) {
      raw += entry.key.xp * entry.value;
    }
    final adjusted = raw * encounterMultiplier(total);
    final candidate = GeneratedEncounter(
      entries: [
        for (final entry in counts.entries)
          EncounterEntry(monsterId: entry.key.id, count: entry.value),
      ],
      rawXp: raw,
      adjustedXp: adjusted,
    );
    if (adjusted >= low && adjusted < high) return candidate;
    final gap = (adjusted - target).abs();
    if (gap < bestGap) {
      bestGap = gap;
      best = candidate;
    }
  }
  return best;
}

// ---- Генератор добычи ----

/// Уровень добычи по среднему уровню группы: 1 — до 4, 2 — до 10, 3 — до 16, 4 — выше.
int lootTierFor(List<int> levels) {
  if (levels.isEmpty) return 1;
  final average = levels.reduce((a, b) => a + b) / levels.length;
  if (average <= 4) return 1;
  if (average <= 10) return 2;
  if (average <= 16) return 3;
  return 4;
}

/// Упрощённые диапазоны золота по уровню добычи (не таблицы DMG).
const Map<int, (int, int)> lootGoldRanges = {
  1: (20, 120),
  2: (150, 600),
  3: (600, 2500),
  4: (2500, 8000),
};

/// Редкости магических предметов по уровню добычи.
const Map<int, List<String>> lootRarities = {
  1: ['Common', 'Uncommon'],
  2: ['Uncommon', 'Rare'],
  3: ['Rare', 'Very Rare'],
  4: ['Very Rare', 'Legendary'],
};

class LootRoll {
  const LootRoll({required this.gold, required this.items});

  final int gold;
  final List<String> items;
}

/// Случайная добыча: золото и 0–2 магических предмета нужной редкости.
LootRoll rollLoot({
  required int tier,
  required List<SrdItem> magicItems,
  required math.Random random,
}) {
  final range = lootGoldRanges[tier] ?? lootGoldRanges[1]!;
  final gold = range.$1 + random.nextInt(range.$2 - range.$1 + 1);
  final rarities = lootRarities[tier] ?? lootRarities[1]!;
  final pool = [
    for (final item in magicItems)
      if (item.isMagic && rarities.contains(item.rarity)) item,
  ];
  final items = <String>[];
  if (pool.isNotEmpty && random.nextInt(100) < 60) {
    final count = 1 + random.nextInt(2);
    for (var i = 0; i < count; i++) {
      // Ключ каталога — стабильный id предмета.
      items.add(pool[random.nextInt(pool.length)].id);
    }
  }
  return LootRoll(gold: gold, items: items);
}

// ---- Бой: инициатива и очерёдность ходов ----

/// Бросок инициативы: d20 + модификатор.
int rollInitiative(math.Random random, int modifier) =>
    1 + random.nextInt(20) + modifier;

/// Порядок хода: по убыванию инициативы; без броска — в конце.
/// При равенстве сохраняется порядок добавления.
List<Combatant> initiativeOrder(List<Combatant> combatants) {
  final sorted = [...combatants];
  sorted.sort((a, b) {
    final ai = a.initiative;
    final bi = b.initiative;
    if (ai == null && bi == null) return 0;
    if (ai == null) return 1;
    if (bi == null) return -1;
    return bi.compareTo(ai);
  });
  return sorted;
}

/// Следующий участник после текущего. wrapped — true, если начался новый раунд.
({String? id, bool wrapped}) nextTurn(BattleState battle) {
  final order = initiativeOrder(battle.combatants);
  if (order.isEmpty) return (id: null, wrapped: false);
  final index = order.indexWhere((c) => c.id == battle.currentId);
  if (index < 0) return (id: order.first.id, wrapped: false);
  final next = (index + 1) % order.length;
  return (id: order[next].id, wrapped: next == 0);
}

/// HP в пределах 0..максимум.
int clampHp(int hp, int maxHp) => hp.clamp(0, maxHp < 0 ? 0 : maxHp).toInt();
