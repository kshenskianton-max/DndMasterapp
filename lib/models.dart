import 'dart:math';

/// Уникальный id: время и случайная часть.
String newId() {
  final random = Random();
  return DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
      random.nextInt(1 << 30).toRadixString(36);
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}

List<T> _readList<T>(
  Object? raw,
  T Function(Map<String, dynamic> json) fromJson,
) {
  final items = raw as List<dynamic>? ?? const <dynamic>[];
  return [for (final item in items) fromJson(item as Map<String, dynamic>)];
}

enum LevelMode { xp, milestone }

enum QuestKind { main, side }

enum QuestStatus { active, completed, failed }

enum NoteCategory { npc, place, organization, plot, other }

enum AppThemeMode { dark, light }

class XpEntry {
  const XpEntry({
    required this.id,
    required this.amount,
    required this.reason,
    required this.at,
  });

  factory XpEntry.fromJson(Map<String, dynamic> json) => XpEntry(
    id: json['id'] as String,
    amount: json['amount'] as int,
    reason: json['reason'] as String? ?? '',
    at: DateTime.parse(json['at'] as String),
  );

  final String id;
  final int amount;
  final String reason;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'reason': reason,
    'at': at.toIso8601String(),
  };
}

class Character {
  const Character({
    required this.id,
    required this.name,
    required this.classKey,
    required this.level,
    required this.xp,
    this.xpLog = const [],
  });

  factory Character.fromJson(Map<String, dynamic> json) => Character(
    id: json['id'] as String,
    name: json['name'] as String,
    classKey: json['classKey'] as String,
    level: json['level'] as int,
    xp: json['xp'] as int,
    xpLog: _readList(json['xpLog'], XpEntry.fromJson),
  );

  final String id;
  final String name;
  final String classKey;
  final int level;
  final int xp;
  final List<XpEntry> xpLog;

  Character copyWith({
    String? name,
    String? classKey,
    int? level,
    int? xp,
    List<XpEntry>? xpLog,
  }) => Character(
    id: id,
    name: name ?? this.name,
    classKey: classKey ?? this.classKey,
    level: level ?? this.level,
    xp: xp ?? this.xp,
    xpLog: xpLog ?? this.xpLog,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'classKey': classKey,
    'level': level,
    'xp': xp,
    'xpLog': [for (final entry in xpLog) entry.toJson()],
  };
}

class QuestStep {
  const QuestStep({
    required this.id,
    required this.title,
    this.done = false,
    this.rewardXp = 0,
    this.splitEqual = true,
    this.grantedXp = const {},
  });

  factory QuestStep.fromJson(Map<String, dynamic> json) => QuestStep(
    id: json['id'] as String,
    title: json['title'] as String,
    done: json['done'] as bool? ?? false,
    rewardXp: json['rewardXp'] as int? ?? 0,
    splitEqual: json['splitEqual'] as bool? ?? true,
    grantedXp: {
      for (final entry
          in (json['grantedXp'] as Map<String, dynamic>? ?? const {}).entries)
        entry.key: entry.value as int,
    },
  );

  final String id;
  final String title;
  final bool done;

  /// Опыт за этап. Делится поровну между персонажами, если [splitEqual].
  final int rewardXp;
  final bool splitEqual;

  /// Сколько опыта каждому персонажу выдано за этап (для отката).
  final Map<String, int> grantedXp;

  QuestStep copyWith({
    String? title,
    bool? done,
    int? rewardXp,
    bool? splitEqual,
    Map<String, int>? grantedXp,
  }) => QuestStep(
    id: id,
    title: title ?? this.title,
    done: done ?? this.done,
    rewardXp: rewardXp ?? this.rewardXp,
    splitEqual: splitEqual ?? this.splitEqual,
    grantedXp: grantedXp ?? this.grantedXp,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'done': done,
    'rewardXp': rewardXp,
    'splitEqual': splitEqual,
    'grantedXp': grantedXp,
  };
}

class QuestEvent {
  const QuestEvent({required this.at, required this.text});

  factory QuestEvent.fromJson(Map<String, dynamic> json) => QuestEvent(
    at: DateTime.parse(json['at'] as String),
    text: json['text'] as String,
  );

  final DateTime at;
  final String text;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'text': text};
}

class Quest {
  const Quest({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.kind,
    required this.status,
    this.steps = const [],
    this.history = const [],
    this.rewardXp = 0,
    this.rewardGold = 0,
    this.rewardItems = const [],
    this.rewardsGranted = false,
    this.splitEqual = true,
    this.grantedXp = const {},
  });

  factory Quest.fromJson(Map<String, dynamic> json) => Quest(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    location: json['location'] as String? ?? '',
    kind: _enumByName(QuestKind.values, json['kind'], QuestKind.side),
    status: _enumByName(QuestStatus.values, json['status'], QuestStatus.active),
    steps: _readList(json['steps'], QuestStep.fromJson),
    history: _readList(json['history'], QuestEvent.fromJson),
    rewardXp: json['rewardXp'] as int? ?? 0,
    rewardGold: json['rewardGold'] as int? ?? 0,
    rewardItems: [
      for (final item in json['rewardItems'] as List<dynamic>? ?? const [])
        item as String,
    ],
    rewardsGranted: json['rewardsGranted'] as bool? ?? false,
    splitEqual: json['splitEqual'] as bool? ?? true,
    grantedXp: {
      for (final entry
          in (json['grantedXp'] as Map<String, dynamic>? ?? const {}).entries)
        entry.key: entry.value as int,
    },
  );

  final String id;
  final String title;
  final String description;
  final String location;
  final QuestKind kind;
  final QuestStatus status;
  final List<QuestStep> steps;
  final List<QuestEvent> history;

  /// Награды за квест: опыт всей группе, золото в казну, предметы в казну.
  final int rewardXp;
  final int rewardGold;
  final List<String> rewardItems;
  final bool rewardsGranted;

  /// Делить опыт награды поровну между персонажами (по умолчанию да).
  final bool splitEqual;

  /// Сколько опыта получил каждый персонаж при выдаче (для отката).
  final Map<String, int> grantedXp;

  Quest copyWith({
    String? title,
    String? description,
    String? location,
    QuestKind? kind,
    QuestStatus? status,
    List<QuestStep>? steps,
    List<QuestEvent>? history,
    int? rewardXp,
    int? rewardGold,
    List<String>? rewardItems,
    bool? rewardsGranted,
    bool? splitEqual,
    Map<String, int>? grantedXp,
  }) => Quest(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    location: location ?? this.location,
    kind: kind ?? this.kind,
    status: status ?? this.status,
    steps: steps ?? this.steps,
    history: history ?? this.history,
    rewardXp: rewardXp ?? this.rewardXp,
    rewardGold: rewardGold ?? this.rewardGold,
    rewardItems: rewardItems ?? this.rewardItems,
    rewardsGranted: rewardsGranted ?? this.rewardsGranted,
    splitEqual: splitEqual ?? this.splitEqual,
    grantedXp: grantedXp ?? this.grantedXp,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'location': location,
    'kind': kind.name,
    'status': status.name,
    'steps': [for (final step in steps) step.toJson()],
    'history': [for (final event in history) event.toJson()],
    'rewardXp': rewardXp,
    'rewardGold': rewardGold,
    'rewardItems': rewardItems,
    'rewardsGranted': rewardsGranted,
    'splitEqual': splitEqual,
    'grantedXp': grantedXp,
  };
}

class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.updatedAt,
    this.blockIds = const [],
    this.secret = '',
  });

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String? ?? '',
    category: _enumByName(
      NoteCategory.values,
      json['category'],
      NoteCategory.other,
    ),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    blockIds: [
      for (final id in json['blockIds'] as List<dynamic>? ?? const [])
        id as String,
    ],
    secret: json['secret'] as String? ?? '',
  );

  final String id;
  final String title;
  final String body;
  final NoteCategory category;
  final DateTime updatedAt;

  /// Блоки сюжетной доски, к которым привязана карточка.
  final List<String> blockIds;

  /// Секрет: видит только мастер, открывается отдельным действием.
  final String secret;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category.name,
    'updatedAt': updatedAt.toIso8601String(),
    'blockIds': blockIds,
    'secret': secret,
  };
}

enum MarkerKind { city, village, dungeon, camp, landmark, other }

/// Метка на карте. Координаты — в клетках (центр клетки).
class MapMarker {
  const MapMarker({
    required this.id,
    required this.name,
    required this.kind,
    required this.x,
    required this.y,
    this.note = '',
    this.distanceKm,
    this.size = 24,
    this.color = 0,
    this.noteId = '',
  });

  factory MapMarker.fromJson(Map<String, dynamic> json) => MapMarker(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: _enumByName(MarkerKind.values, json['kind'], MarkerKind.other),
    x: (json['x'] as num).toDouble(),
    y: (json['y'] as num).toDouble(),
    note: json['note'] as String? ?? '',
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    size: (json['size'] as num? ?? 24).toDouble(),
    color: json['color'] as int? ?? 0,
    noteId: json['noteId'] as String? ?? '',
  );

  final String id;
  final String name;
  final MarkerKind kind;
  final double x;
  final double y;
  final String note;

  /// Расстояние до метки в километрах, задаётся Мастером вручную.
  final double? distanceKm;

  /// Размер маркера в px (слайдер «мелкая — крупная»).
  final double size;

  /// Индекс цвета метки в палитре (0..5).
  final int color;

  /// Связанная заметка (NPC или место); пусто — не связано.
  final String noteId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'size': size,
    'color': color,
    'x': x,
    'y': y,
    'note': note,
    'distanceKm': distanceKm,
    'noteId': noteId,
  };
}

/// Карта кампании: масштаб, положение группы и метки.
class CampaignMap {
  const CampaignMap({
    this.kmPerCell = 1,
    this.partyX = 1.5,
    this.partyY = 1.5,
    this.markers = const [],
    this.imageRef,
    this.fitToGrid = true,
  });

  factory CampaignMap.fromJson(Map<String, dynamic> json) => CampaignMap(
    kmPerCell: (json['kmPerCell'] as num?)?.toDouble() ?? 1,
    partyX: (json['partyX'] as num?)?.toDouble() ?? 1.5,
    partyY: (json['partyY'] as num?)?.toDouble() ?? 1.5,
    markers: _readList(json['markers'], MapMarker.fromJson),
    imageRef: json['imageRef'] as String?,
    fitToGrid: json['fitToGrid'] as bool? ?? true,
  );

  final double kmPerCell;
  final double partyX;
  final double partyY;
  final List<MapMarker> markers;

  /// Ссылка на картинку карты (см. ImageStore); null — без картинки.
  final String? imageRef;

  /// Картинка растягивается по клеткам (true) или вписывается целиком (false).
  final bool fitToGrid;

  CampaignMap copyWith({
    double? kmPerCell,
    double? partyX,
    double? partyY,
    List<MapMarker>? markers,
    String? imageRef,
    bool clearImage = false,
    bool? fitToGrid,
  }) => CampaignMap(
    kmPerCell: kmPerCell ?? this.kmPerCell,
    partyX: partyX ?? this.partyX,
    partyY: partyY ?? this.partyY,
    markers: markers ?? this.markers,
    imageRef: clearImage ? null : (imageRef ?? this.imageRef),
    fitToGrid: fitToGrid ?? this.fitToGrid,
  );

  Map<String, dynamic> toJson() => {
    'kmPerCell': kmPerCell,
    'partyX': partyX,
    'partyY': partyY,
    'markers': [for (final m in markers) m.toJson()],
    'imageRef': imageRef,
    'fitToGrid': fitToGrid,
  };
}

class MapLocation {
  const MapLocation({
    required this.id,
    required this.name,
    this.map = const CampaignMap(),
  });

  factory MapLocation.fromJson(Map<String, dynamic> json) => MapLocation(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    map: json['map'] == null
        ? const CampaignMap()
        : CampaignMap.fromJson(json['map'] as Map<String, dynamic>),
  );

  final String id;
  final String name;
  final CampaignMap map;

  MapLocation copyWith({String? name, CampaignMap? map}) =>
      MapLocation(id: id, name: name ?? this.name, map: map ?? this.map);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'map': map.toJson(),
  };
}

/// Позиция казны: ссылка на каталог (английское название SRD как ключ)
/// и количество. Общая для группы, без привязки к персонажам.
class TreasuryItem {
  const TreasuryItem({required this.ref, this.quantity = 1});

  factory TreasuryItem.fromJson(Map<String, dynamic> json) => TreasuryItem(
    ref: json['ref'] as String,
    quantity: json['quantity'] as int? ?? 1,
  );

  final String ref;
  final int quantity;

  TreasuryItem copyWith({int? quantity}) =>
      TreasuryItem(ref: ref, quantity: quantity ?? this.quantity);

  Map<String, dynamic> toJson() => {'ref': ref, 'quantity': quantity};
}

enum TreasuryOpKind { adjust, items, loot, reward, reverse }

/// Операция казны. [goldDelta] и [itemDeltas] — знаковые изменения.
/// Отмена создаёт обратную операцию ([reverses]); исходная помечается
/// [reversedBy] и остаётся в ленте как аудит.
class TreasuryOperation {
  const TreasuryOperation({
    required this.id,
    required this.at,
    required this.kind,
    required this.reason,
    this.goldDelta = 0,
    this.itemDeltas = const {},
    this.questId,
    this.reverses,
    this.reversedBy,
  });

  factory TreasuryOperation.fromJson(
    Map<String, dynamic> json,
  ) => TreasuryOperation(
    id: json['id'] as String,
    at: DateTime.parse(json['at'] as String),
    kind: _enumByName(
      TreasuryOpKind.values,
      json['kind'],
      TreasuryOpKind.adjust,
    ),
    reason: json['reason'] as String? ?? '',
    goldDelta: json['goldDelta'] as int? ?? 0,
    itemDeltas: {
      for (final e
          in (json['itemDeltas'] as Map<String, dynamic>? ?? const {}).entries)
        e.key: e.value as int,
    },
    questId: json['questId'] as String?,
    reverses: json['reverses'] as String?,
    reversedBy: json['reversedBy'] as String?,
  );

  final String id;
  final DateTime at;
  final TreasuryOpKind kind;
  final String reason;
  final int goldDelta;
  final Map<String, int> itemDeltas;
  final String? questId;
  final String? reverses;
  final String? reversedBy;

  TreasuryOperation copyWith({
    DateTime? at,
    int? goldDelta,
    String? reversedBy,
  }) => TreasuryOperation(
    id: id,
    at: at ?? this.at,
    kind: kind,
    reason: reason,
    goldDelta: goldDelta ?? this.goldDelta,
    itemDeltas: itemDeltas,
    questId: questId,
    reverses: reverses,
    reversedBy: reversedBy ?? this.reversedBy,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    'kind': kind.name,
    'reason': reason,
    'goldDelta': goldDelta,
    'itemDeltas': itemDeltas,
    'questId': questId,
    'reverses': reverses,
    'reversedBy': reversedBy,
  };
}

/// Слияние позиций по ссылке. Порядок первого появления сохраняется,
/// нулевые и отрицательные количества отбрасываются.
List<TreasuryItem> mergeTreasury(Iterable<TreasuryItem> items) {
  final totals = <String, int>{};
  for (final t in items) {
    totals[t.ref] = (totals[t.ref] ?? 0) + t.quantity;
  }
  return [
    for (final e in totals.entries)
      if (e.value > 0) TreasuryItem(ref: e.key, quantity: e.value),
  ];
}

/// Казна из JSON. Старый формат (`loot` — список строк) мигрирует
/// слиянием одинаковых названий.
List<TreasuryItem> _readTreasury(Map<String, dynamic> json) {
  if (json['treasury'] != null) {
    return _readList(json['treasury'], TreasuryItem.fromJson);
  }
  return mergeTreasury([
    for (final name in json['loot'] as List<dynamic>? ?? const [])
      TreasuryItem(ref: name as String),
  ]);
}

class Campaign {
  const Campaign({
    required this.id,
    required this.name,
    required this.description,
    required this.levelMode,
    required this.createdAt,
    this.characters = const [],
    this.quests = const [],
    this.notes = const [],
    this.map = const CampaignMap(),
    this.plot = const PlotBoard(),
    this.templates = const [],
    this.gold = 0,
    this.treasury = const [],
    this.treasuryOps = const [],
    this.log = const [],
    this.battle = const BattleState(),
    this.locations = const [],
  });

  factory Campaign.fromJson(Map<String, dynamic> json) => Campaign(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    levelMode: _enumByName(LevelMode.values, json['levelMode'], LevelMode.xp),
    createdAt: DateTime.parse(json['createdAt'] as String),
    characters: _readList(json['characters'], Character.fromJson),
    quests: _readList(json['quests'], Quest.fromJson),
    notes: _readList(json['notes'], Note.fromJson),
    map: json['map'] == null
        ? const CampaignMap()
        : CampaignMap.fromJson(json['map'] as Map<String, dynamic>),
    plot: json['plot'] == null
        ? const PlotBoard()
        : PlotBoard.fromJson(json['plot'] as Map<String, dynamic>),
    templates: _readList(json['templates'], EncounterTemplate.fromJson),
    gold: json['gold'] as int? ?? 0,
    treasury: _readTreasury(json),
    treasuryOps: _readList(json['treasuryOps'], TreasuryOperation.fromJson),
    log: _readList(json['log'], CampaignLogEntry.fromJson),
    battle: json['battle'] == null
        ? const BattleState()
        : BattleState.fromJson(json['battle'] as Map<String, dynamic>),
    locations: _readList(json['locations'], MapLocation.fromJson),
  );

  final String id;
  final String name;
  final String description;
  final LevelMode levelMode;
  final DateTime createdAt;
  final List<Character> characters;
  final List<Quest> quests;
  final List<Note> notes;
  final CampaignMap map;
  final PlotBoard plot;
  final List<EncounterTemplate> templates;

  /// Казна группы: золото и предметы, которые можно выдать персонажам.
  final int gold;
  final List<TreasuryItem> treasury;

  /// Журнал операций казны: каждая правка, с возможностью отмены откатом.
  final List<TreasuryOperation> treasuryOps;

  /// История кампании: события, бои, добыча, квесты, опыт.
  final List<CampaignLogEntry> log;

  /// Активный набор существ, участники и состояние поля боя.
  final BattleState battle;

  /// Локации кампании (вкладки карты после «Глобальной»).
  final List<MapLocation> locations;

  Campaign copyWith({
    String? name,
    String? description,
    LevelMode? levelMode,
    List<Character>? characters,
    List<Quest>? quests,
    List<Note>? notes,
    CampaignMap? map,
    PlotBoard? plot,
    List<EncounterTemplate>? templates,
    int? gold,
    List<TreasuryItem>? treasury,
    List<TreasuryOperation>? treasuryOps,
    List<CampaignLogEntry>? log,
    BattleState? battle,
    List<MapLocation>? locations,
  }) => Campaign(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    levelMode: levelMode ?? this.levelMode,
    createdAt: createdAt,
    characters: characters ?? this.characters,
    quests: quests ?? this.quests,
    notes: notes ?? this.notes,
    map: map ?? this.map,
    plot: plot ?? this.plot,
    templates: templates ?? this.templates,
    gold: gold ?? this.gold,
    treasury: treasury ?? this.treasury,
    treasuryOps: treasuryOps ?? this.treasuryOps,
    log: log ?? this.log,
    battle: battle ?? this.battle,
    locations: locations ?? this.locations,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'levelMode': levelMode.name,
    'map': map.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'characters': [for (final c in characters) c.toJson()],
    'quests': [for (final q in quests) q.toJson()],
    'notes': [for (final n in notes) n.toJson()],
    'plot': plot.toJson(),
    'templates': [for (final t in templates) t.toJson()],
    'gold': gold,
    'treasury': [for (final t in treasury) t.toJson()],
    'treasuryOps': [for (final o in treasuryOps) o.toJson()],
    'log': [for (final entry in log) entry.toJson()],
    'battle': battle.toJson(),
    'locations': [for (final l in locations) l.toJson()],
  };
}

/// Участник боя: существо из набора или персонаж группы.
class Combatant {
  const Combatant({
    required this.id,
    required this.name,
    required this.maxHp,
    required this.hp,
    this.monsterId,
    this.isPlayer = false,
    this.initMod = 0,
    this.initiative,
    this.x,
    this.y,
  });

  factory Combatant.fromJson(Map<String, dynamic> json) => Combatant(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    monsterId: json['monsterId'] as String?,
    isPlayer: json['isPlayer'] as bool? ?? false,
    maxHp: json['maxHp'] as int? ?? 1,
    hp: json['hp'] as int? ?? 1,
    initMod: json['initMod'] as int? ?? 0,
    initiative: json['initiative'] as int?,
    x: json['x'] as int?,
    y: json['y'] as int?,
  );

  final String id;
  final String name;
  final String? monsterId;
  final bool isPlayer;
  final int maxHp;
  final int hp;

  /// Модификатор инициативы (ловкость), для существ из бестиария.
  final int initMod;
  final int? initiative;

  /// Клетка поля боя; null — участник не на поле.
  final int? x;
  final int? y;

  bool get onField => x != null && y != null;

  /// [clearInitiative] и [clearPosition] снимают значения явно.
  Combatant copyWith({
    String? name,
    int? hp,
    int? maxHp,
    int? initiative,
    bool clearInitiative = false,
    int? x,
    int? y,
    bool clearPosition = false,
  }) => Combatant(
    id: id,
    name: name ?? this.name,
    monsterId: monsterId,
    isPlayer: isPlayer,
    maxHp: maxHp ?? this.maxHp,
    hp: hp ?? this.hp,
    initMod: initMod,
    initiative: clearInitiative ? null : (initiative ?? this.initiative),
    x: clearPosition ? null : (x ?? this.x),
    y: clearPosition ? null : (y ?? this.y),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'monsterId': monsterId,
    'isPlayer': isPlayer,
    'maxHp': maxHp,
    'hp': hp,
    'initMod': initMod,
    'initiative': initiative,
    'x': x,
    'y': y,
  };
}

/// Состояние боя: участники, раунд, чей ход, размер поля и масштаб клетки.
/// round == 0 — бой не начат.
class BattleState {
  const BattleState({
    this.combatants = const [],
    this.round = 0,
    this.currentId,
    this.cols = 20,
    this.rows = 15,
    this.cellFeet = 5,
    this.backgroundRef,
    this.sourceTitle,
    this.log = const [],
  });

  factory BattleState.fromJson(Map<String, dynamic> json) => BattleState(
    combatants: _readList(json['combatants'], Combatant.fromJson),
    round: json['round'] as int? ?? 0,
    currentId: json['currentId'] as String?,
    cols: json['cols'] as int? ?? 20,
    rows: json['rows'] as int? ?? 15,
    cellFeet: json['cellFeet'] as int? ?? 5,
    backgroundRef: json['backgroundRef'] as String?,
    sourceTitle: json['sourceTitle'] as String?,
    log: [
      for (final line in json['log'] as List<dynamic>? ?? const [])
        line as String,
    ],
  );

  final List<Combatant> combatants;
  final String? backgroundRef;
  final int round;
  final String? currentId;
  final int cols;
  final int rows;
  final int cellFeet;

  /// Название блока доски, из которого собран состав (null — собран вручную).
  final String? sourceTitle;

  /// Последние две строки действий боя.
  final List<String> log;

  bool get started => round > 0;

  BattleState copyWith({
    List<Combatant>? combatants,
    int? round,
    String? currentId,
    bool clearCurrent = false,
    int? cols,
    int? rows,
    int? cellFeet,
    String? backgroundRef,
    bool clearBackground = false,
    String? sourceTitle,
    bool clearSource = false,
    List<String>? log,
  }) => BattleState(
    backgroundRef: clearBackground
        ? null
        : (backgroundRef ?? this.backgroundRef),
    combatants: combatants ?? this.combatants,
    round: round ?? this.round,
    currentId: clearCurrent ? null : (currentId ?? this.currentId),
    cols: cols ?? this.cols,
    rows: rows ?? this.rows,
    cellFeet: cellFeet ?? this.cellFeet,
    sourceTitle: clearSource ? null : (sourceTitle ?? this.sourceTitle),
    log: log ?? this.log,
  );

  /// Добавляет строку в ленту, оставляя последние две.
  BattleState withLog(String line) {
    final all = [...log, line];
    return copyWith(log: all.length > 2 ? all.sublist(all.length - 2) : all);
  }

  Map<String, dynamic> toJson() => {
    'combatants': [for (final c in combatants) c.toJson()],
    'round': round,
    'currentId': currentId,
    'cols': cols,
    'rows': rows,
    'cellFeet': cellFeet,
    'backgroundRef': backgroundRef,
    'sourceTitle': sourceTitle,
    'log': log,
  };
}

/// Тип записи истории кампании.
enum LogKind { event, encounter, loot, quest, xp }

/// Запись истории кампании.
class CampaignLogEntry {
  const CampaignLogEntry({
    required this.id,
    required this.at,
    required this.kind,
    required this.text,
  });

  factory CampaignLogEntry.fromJson(Map<String, dynamic> json) =>
      CampaignLogEntry(
        id: json['id'] as String,
        at: DateTime.parse(json['at'] as String),
        kind: _enumByName(LogKind.values, json['kind'], LogKind.event),
        text: json['text'] as String? ?? '',
      );

  final String id;
  final DateTime at;
  final LogKind kind;
  final String text;

  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    'kind': kind.name,
    'text': text,
  };
}

/// Блок сюжетной доски: название и текст, позиция на холсте.
enum PlotStatus { notStarted, current, done }

/// Враги блока доски: существо из бестиария и количество (кнопка «В бой»).
class BlockEnemy {
  const BlockEnemy({
    required this.monsterId,
    required this.name,
    required this.count,
  });

  factory BlockEnemy.fromJson(Map<String, dynamic> json) => BlockEnemy(
    monsterId: json['monsterId'] as String,
    name: json['name'] as String? ?? '',
    count: json['count'] as int? ?? 1,
  );

  final String monsterId;
  final String name;
  final int count;

  Map<String, dynamic> toJson() => {
    'monsterId': monsterId,
    'name': name,
    'count': count,
  };
}

class PlotBlock {
  const PlotBlock({
    required this.id,
    required this.title,
    required this.text,
    required this.x,
    required this.y,
    this.color = 3,
    this.status = PlotStatus.notStarted,
    this.enemies = const [],
  });

  factory PlotBlock.fromJson(Map<String, dynamic> json) => PlotBlock(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    text: json['text'] as String? ?? '',
    x: (json['x'] as num? ?? 0).toDouble(),
    y: (json['y'] as num? ?? 0).toDouble(),
    color: json['color'] as int? ?? 3,
    status: _enumByName(
      PlotStatus.values,
      json['status'],
      PlotStatus.notStarted,
    ),
    enemies: _readList(json['enemies'], BlockEnemy.fromJson),
  );

  final String id;
  final String title;
  final String text;
  final double x;
  final double y;

  /// Индекс цвета блока в палитре меток (0..5).
  final int color;
  final PlotStatus status;
  final List<BlockEnemy> enemies;

  PlotBlock copyWith({
    String? title,
    String? text,
    double? x,
    double? y,
    int? color,
    PlotStatus? status,
    List<BlockEnemy>? enemies,
  }) => PlotBlock(
    id: id,
    title: title ?? this.title,
    text: text ?? this.text,
    x: x ?? this.x,
    y: y ?? this.y,
    color: color ?? this.color,
    status: status ?? this.status,
    enemies: enemies ?? this.enemies,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'x': x,
    'y': y,
    'color': color,
    'status': status.name,
    'enemies': [for (final e in enemies) e.toJson()],
  };
}

/// Стрелка между блоками сюжетной доски: от [fromId] к [toId].
class PlotLink {
  const PlotLink({required this.id, required this.fromId, required this.toId});

  factory PlotLink.fromJson(Map<String, dynamic> json) => PlotLink(
    id: json['id'] as String,
    fromId: json['fromId'] as String,
    toId: json['toId'] as String,
  );

  final String id;
  final String fromId;
  final String toId;

  Map<String, dynamic> toJson() => {'id': id, 'fromId': fromId, 'toId': toId};
}

/// Сюжетная доска кампании.
class PlotBoard {
  const PlotBoard({this.blocks = const [], this.links = const []});

  factory PlotBoard.fromJson(Map<String, dynamic> json) => PlotBoard(
    blocks: _readList(json['blocks'], PlotBlock.fromJson),
    links: _readList(json['links'], PlotLink.fromJson),
  );

  final List<PlotBlock> blocks;
  final List<PlotLink> links;

  PlotBoard copyWith({List<PlotBlock>? blocks, List<PlotLink>? links}) =>
      PlotBoard(blocks: blocks ?? this.blocks, links: links ?? this.links);

  Map<String, dynamic> toJson() => {
    'blocks': [for (final b in blocks) b.toJson()],
    'links': [for (final l in links) l.toJson()],
  };
}

/// Строка заготовки: существо из бестиария и количество.
class EncounterEntry {
  const EncounterEntry({required this.monsterId, required this.count});

  factory EncounterEntry.fromJson(Map<String, dynamic> json) => EncounterEntry(
    monsterId: json['monsterId'] as String,
    count: json['count'] as int? ?? 1,
  );

  final String monsterId;
  final int count;

  EncounterEntry copyWith({int? count}) =>
      EncounterEntry(monsterId: monsterId, count: count ?? this.count);

  Map<String, dynamic> toJson() => {'monsterId': monsterId, 'count': count};
}

/// Собственная заготовка энкаунтера кампании.
class EncounterTemplate {
  const EncounterTemplate({
    required this.id,
    required this.name,
    required this.entries,
    this.notes = '',
  });

  factory EncounterTemplate.fromJson(Map<String, dynamic> json) =>
      EncounterTemplate(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        entries: _readList(json['entries'], EncounterEntry.fromJson),
      );

  final String id;
  final String name;
  final String notes;
  final List<EncounterEntry> entries;

  EncounterTemplate copyWith({
    String? name,
    String? notes,
    List<EncounterEntry>? entries,
  }) => EncounterTemplate(
    id: id,
    name: name ?? this.name,
    notes: notes ?? this.notes,
    entries: entries ?? this.entries,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'notes': notes,
    'entries': [for (final e in entries) e.toJson()],
  };
}

/// Корневой документ хранения. [library] — общая библиотека (заполняется
/// на этапах 2 и далее), [campaigns] — данные кампаний.
class AppData {
  const AppData({
    required this.campaigns,
    required this.activeCampaignId,
    required this.theme,
    this.library = const {},
    this.language = 'ru',
    this.favorites = const [],
    this.recent = const [],
    this.textScale = 'normal',
  });

  factory AppData.empty() => const AppData(
    campaigns: [],
    activeCampaignId: null,
    theme: AppThemeMode.dark,
  );

  /// Текущая версия схемы. При изменении формата добавлять миграцию.
  static const int schemaVersion = 1;

  final List<Campaign> campaigns;
  final String? activeCampaignId;
  final AppThemeMode theme;
  final Map<String, dynamic> library;

  /// Код языка интерфейса: 'ru' или 'en'.
  final String language;

  /// Избранное и недавние справочника: ключи вида m:id (существо), i:id (предмет).
  final List<String> favorites;
  final List<String> recent;

  /// Размер текста: 'normal', 'large' или 'xlarge'.
  final String textScale;

  AppData copyWith({
    List<Campaign>? campaigns,
    String? activeCampaignId,
    bool clearActive = false,
    AppThemeMode? theme,
    String? language,
    List<String>? favorites,
    List<String>? recent,
    String? textScale,
  }) => AppData(
    campaigns: campaigns ?? this.campaigns,
    activeCampaignId: clearActive
        ? null
        : (activeCampaignId ?? this.activeCampaignId),
    theme: theme ?? this.theme,
    library: library,
    language: language ?? this.language,
    favorites: favorites ?? this.favorites,
    recent: recent ?? this.recent,
    textScale: textScale ?? this.textScale,
  );

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
    campaigns: _readList(json['campaigns'], Campaign.fromJson),
    activeCampaignId: json['activeCampaignId'] as String?,
    theme: json['theme'] == 'light' || json['theme'] == 'neutralLight'
        ? AppThemeMode.light
        : AppThemeMode.dark,
    library: json['library'] as Map<String, dynamic>? ?? const {},
    language: switch (json['language']) {
      'en' => 'en',
      _ => 'ru',
    },
    favorites: [
      for (final v in json['favorites'] as List<dynamic>? ?? const [])
        v as String,
    ],
    recent: [
      for (final v in json['recent'] as List<dynamic>? ?? const []) v as String,
    ],
    textScale: switch (json['textScale']) {
      'large' => 'large',
      'xlarge' => 'xlarge',
      _ => 'normal',
    },
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'campaigns': [for (final c in campaigns) c.toJson()],
    'activeCampaignId': activeCampaignId,
    'theme': theme.name,
    'library': library,
    'language': language,
    'favorites': favorites,
    'recent': recent,
    'textScale': textScale,
  };
}
