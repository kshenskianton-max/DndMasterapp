import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart' as engine;
import 'image_store.dart';
import 'models.dart';

/// Состояние приложения и локальное хранение (один JSON-документ).
/// Каждое изменение сохраняется сразу.
class AppStore extends ChangeNotifier {
  AppStore._(this._prefs, AppData data)
    : _data = data,
      themeListenable = ValueNotifier<AppThemeMode>(data.theme);

  static const String storageKey = 'dnd_master_data';

  final SharedPreferences _prefs;
  AppData _data;

  /// Отдельный notifier темы: смена темы не перестраивает остальные экраны.
  final ValueNotifier<AppThemeMode> themeListenable;

  static Future<AppStore> open(SharedPreferences prefs) async {
    return AppStore._(prefs, _load(prefs));
  }

  static AppData _load(SharedPreferences prefs) {
    final raw = prefs.getString(storageKey);
    if (raw == null) return AppData.empty();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AppData.fromJson(_migrate(json));
    } catch (_) {
      // Повреждённые данные не теряем: сохраняем копию под отдельным ключом.
      prefs.setString('$storageKey.broken', raw);
      return AppData.empty();
    }
  }

  /// Миграции схемы. Версия 0 (без поля) и версия 1 совместимы.
  static Map<String, dynamic> _migrate(Map<String, dynamic> json) {
    final version = json['schemaVersion'] as int? ?? 0;
    if (version > AppData.schemaVersion) {
      throw const FormatException('Данные созданы более новой версией');
    }
    return json;
  }

  @override
  void dispose() {
    themeListenable.dispose();
    super.dispose();
  }

  // ---- Чтение ----

  List<Campaign> get campaigns => _data.campaigns;

  String? get activeCampaignId => _data.activeCampaignId;

  AppThemeMode get theme => _data.theme;

  String get language => _data.language;
  String get textScale => _data.textScale;
  List<String> get favorites => _data.favorites;
  List<String> get recent => _data.recent;

  Campaign? get activeCampaign {
    final id = _data.activeCampaignId;
    for (final campaign in _data.campaigns) {
      if (campaign.id == id) return campaign;
    }
    return null;
  }

  // ---- Запись ----

  void _commit(AppData next) {
    _data = next;
    _prefs.setString(storageKey, jsonEncode(_data.toJson()));
    if (themeListenable.value != _data.theme) {
      themeListenable.value = _data.theme;
    }
    notifyListeners();
  }

  void _editCampaign(String campaignId, Campaign Function(Campaign) edit) {
    final campaigns = [
      for (final c in _data.campaigns) c.id == campaignId ? edit(c) : c,
    ];
    _commit(_data.copyWith(campaigns: campaigns));
  }

  void _editActive(Campaign Function(Campaign) edit) {
    final id = _data.activeCampaignId;
    if (id == null) return;
    _editCampaign(id, edit);
  }

  void setTheme(AppThemeMode mode) {
    _commit(_data.copyWith(theme: mode));
  }

  void setLanguage(String code) {
    final value = code == 'en' ? 'en' : 'ru';
    _commit(_data.copyWith(language: value));
  }

  void setTextScale(String code) {
    final value = code == 'large' || code == 'xlarge' ? code : 'normal';
    _commit(_data.copyWith(textScale: value));
  }

  // Избранное и недавние

  bool isFavorite(String key) => _data.favorites.contains(key);

  void toggleFavorite(String key) {
    final list = [..._data.favorites];
    if (!list.remove(key)) list.add(key);
    _commit(_data.copyWith(favorites: list));
  }

  /// Ставит ключ в начало недавних; список не длиннее 20.
  void addRecent(String key) {
    final list = [
      key,
      for (final k in _data.recent)
        if (k != key) k,
    ];
    _commit(_data.copyWith(recent: list.take(20).toList()));
  }

  // Резервная копия

  /// Все данные приложения одной строкой JSON.
  String exportBackup() => jsonEncode(_data.toJson());

  /// Заменяет данные на резервную копию. Возвращает false, если копия не читается.
  bool importBackup(String raw) {
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final next = AppData.fromJson(_migrate(json));
      _commit(next);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Кампании

  String createCampaign(String name, {String description = ''}) {
    final campaign = Campaign(
      id: newId(),
      name: name.trim(),
      description: description,
      levelMode: LevelMode.xp,
      createdAt: DateTime.now(),
    );
    _commit(
      _data.copyWith(
        campaigns: [..._data.campaigns, campaign],
        activeCampaignId: _data.activeCampaignId ?? campaign.id,
      ),
    );
    return campaign.id;
  }

  void renameCampaign(String campaignId, String name, String description) {
    _editCampaign(
      campaignId,
      (c) => c.copyWith(name: name.trim(), description: description),
    );
  }

  void setActiveCampaign(String campaignId) {
    _commit(_data.copyWith(activeCampaignId: campaignId));
  }

  void deleteCampaign(String campaignId) {
    final remaining = [
      for (final c in _data.campaigns)
        if (c.id != campaignId) c,
    ];
    final wasActive = _data.activeCampaignId == campaignId;
    _commit(
      _data.copyWith(
        campaigns: remaining,
        activeCampaignId: wasActive
            ? (remaining.isEmpty ? null : remaining.first.id)
            : _data.activeCampaignId,
        clearActive: wasActive && remaining.isEmpty,
      ),
    );
  }

  void setLevelMode(LevelMode mode) {
    _editActive(
      (c) => c.copyWith(
        levelMode: mode,
        characters: [
          for (final ch in c.characters) engine.recalcLevel(ch, mode),
        ],
      ),
    );
  }

  // Персонажи

  void addCharacter(Character character) {
    _editActive((c) => c.copyWith(characters: [...c.characters, character]));
  }

  void updateCharacter(Character character) {
    _editActive(
      (c) => c.copyWith(
        characters: [
          for (final ch in c.characters) ch.id == character.id ? character : ch,
        ],
      ),
    );
  }

  void deleteCharacter(String characterId) {
    _editActive(
      (c) => c.copyWith(
        characters: [
          for (final ch in c.characters)
            if (ch.id != characterId) ch,
        ],
      ),
    );
  }

  void applyXp(String characterId, int amount, String reason) {
    _editActive(
      (c) => c.copyWith(
        characters: [
          for (final ch in c.characters)
            ch.id == characterId
                ? engine.applyXp(ch, amount, reason, c.levelMode)
                : ch,
        ],
      ),
    );
  }

  void applyXpToGroup(int amount, String reason) {
    _editActive(
      (c) => c.copyWith(
        characters: [
          for (final ch in c.characters)
            engine.applyXp(ch, amount, reason, c.levelMode),
        ],
      ),
    );
  }

  void setCharacterLevel(String characterId, int level, String reason) {
    _editActive(
      (c) => c.copyWith(
        characters: [
          for (final ch in c.characters)
            ch.id == characterId
                ? engine.setLevel(ch, level, reason: reason)
                : ch,
        ],
      ),
    );
  }

  // Квесты

  void saveQuest(Quest quest) {
    _editActive((c) {
      final exists = c.quests.any((q) => q.id == quest.id);
      return c.copyWith(
        quests: exists
            ? [for (final q in c.quests) q.id == quest.id ? quest : q]
            : [...c.quests, quest],
      );
    });
  }

  void deleteQuest(String questId) {
    _editActive(
      (c) => c.copyWith(
        quests: [
          for (final q in c.quests)
            if (q.id != questId) q,
        ],
      ),
    );
  }

  // Журнал и казна

  void addLogEntry(LogKind kind, String text) {
    _editActive(
      (c) => c.copyWith(
        log: [
          ...c.log,
          CampaignLogEntry(
            id: newId(),
            at: DateTime.now(),
            kind: kind,
            text: text,
          ),
        ],
      ),
    );
  }

  void deleteLogEntry(String entryId) {
    _editActive(
      (c) => c.copyWith(
        log: [
          for (final e in c.log)
            if (e.id != entryId) e,
        ],
      ),
    );
  }

  /// Быстрые правки золота подряд сливаются в одну операцию ленты.
  static const String quickGoldReason = 'Быстрая правка';
  static const Duration _mergeWindow = Duration(seconds: 10);

  /// Нехватка для изменения: текст по дефицитным ресурсам или null.
  String? treasuryShortage(
    Campaign campaign, {
    required int goldDelta,
    required Map<String, int> itemDeltas,
  }) {
    final lacks = <String>[];
    final goldLack = -(campaign.gold + goldDelta);
    if (goldLack > 0) lacks.add('золота $goldLack зм');
    for (final e in itemDeltas.entries) {
      final have = _qty(campaign, e.key);
      final lack = -(have + e.value);
      if (lack > 0) lacks.add('${e.key} ×$lack');
    }
    return lacks.isEmpty ? null : 'Не хватает: ${lacks.join(', ')}';
  }

  static int _qty(Campaign campaign, String ref) {
    for (final t in campaign.treasury) {
      if (t.ref == ref) return t.quantity;
    }
    return 0;
  }

  static Map<String, int> _negated(Map<String, int> deltas) {
    return {for (final e in deltas.entries) e.key: -e.value};
  }

  /// Применяет операцию к балансу и казне и пишет её в журнал операций.
  Campaign _applyOp(Campaign c, TreasuryOperation op) {
    final totals = {for (final t in c.treasury) t.ref: t.quantity};
    op.itemDeltas.forEach((ref, delta) {
      totals[ref] = (totals[ref] ?? 0) + delta;
    });
    return c.copyWith(
      gold: c.gold + op.goldDelta,
      treasury: [
        for (final e in totals.entries)
          if (e.value > 0) TreasuryItem(ref: e.key, quantity: e.value),
      ],
      treasuryOps: [...c.treasuryOps, op],
    );
  }

  /// Пополнение казны: золото и предметы (по id каталога).
  void addToTreasury({int gold = 0, List<String> items = const []}) {
    final counts = <String, int>{};
    for (final item in items) {
      counts[item] = (counts[item] ?? 0) + 1;
    }
    _editActive(
      (c) => _applyOp(
        c,
        TreasuryOperation(
          id: newId(),
          at: DateTime.now(),
          kind: TreasuryOpKind.loot,
          reason: 'Добыча',
          goldDelta: gold,
          itemDeltas: counts,
        ),
      ),
    );
  }

  /// Меняет золото на [delta]. Баланс не уходит в минус: при нехватке
  /// ничего не меняется и возвращается false. Быстрые правки подряд
  /// (в пределах 10 секунд) сливаются в одну операцию; баланс при этом
  /// сохраняется сразу, без ожидания.
  bool adjustGold(int delta, {String reason = quickGoldReason}) {
    final campaign = activeCampaign;
    if (campaign == null) return false;
    if (treasuryShortage(campaign, goldDelta: delta, itemDeltas: const {}) !=
        null) {
      return false;
    }
    _editActive((c) {
      final now = DateTime.now();
      final last = c.treasuryOps.isEmpty ? null : c.treasuryOps.last;
      final mergeable =
          reason == quickGoldReason &&
          last != null &&
          last.kind == TreasuryOpKind.adjust &&
          last.reason == quickGoldReason &&
          last.reversedBy == null &&
          now.difference(last.at) < _mergeWindow;
      if (mergeable) {
        return c.copyWith(
          gold: c.gold + delta,
          treasuryOps: [
            ...c.treasuryOps.sublist(0, c.treasuryOps.length - 1),
            last.copyWith(goldDelta: last.goldDelta + delta, at: now),
          ],
        );
      }
      return _applyOp(
        c,
        TreasuryOperation(
          id: newId(),
          at: now,
          kind: TreasuryOpKind.adjust,
          reason: reason,
          goldDelta: delta,
        ),
      );
    });
    return true;
  }

  /// Задаёт количество позиции казны; 0 убирает её целиком.
  void setTreasuryQuantity(
    String ref,
    int quantity, {
    String reason = 'Ручная правка',
  }) {
    final current = treasuryQuantity(ref);
    final delta = quantity - current;
    if (delta == 0) return;
    if (quantity < 0) return;
    _editActive(
      (c) => _applyOp(
        c,
        TreasuryOperation(
          id: newId(),
          at: DateTime.now(),
          kind: TreasuryOpKind.items,
          reason: reason,
          itemDeltas: {ref: delta},
        ),
      ),
    );
  }

  /// Приводит записи казны, сохранённые по английскому названию, к id каталога.
  /// Количества двух записей одного предмета складываются. Баланс и журнал
  /// операций не меняются: это только смена ключа.
  void canonicalizeTreasuryRefs(Map<String, String> nameToId) {
    final campaign = activeCampaign;
    if (campaign == null) return;
    if (!campaign.treasury.any((t) => nameToId.containsKey(t.ref))) return;
    final counts = <String, int>{};
    for (final t in campaign.treasury) {
      final ref = nameToId[t.ref] ?? t.ref;
      counts[ref] = (counts[ref] ?? 0) + t.quantity;
    }
    _editActive(
      (c) => c.copyWith(
        treasury: [
          for (final e in counts.entries)
            if (e.value > 0) TreasuryItem(ref: e.key, quantity: e.value),
        ],
      ),
    );
  }

  /// Количество позиции в казне (0, если её нет).
  int treasuryQuantity(String ref) {
    final campaign = activeCampaign;
    if (campaign == null) return 0;
    return campaign.treasury.where((t) => t.ref == ref).firstOrNull?.quantity ??
        0;
  }

  /// Отметка этапа: «выполнить» начисляет опыт этапа и пишет журнал,
  /// снятие отметки откатывает именно эту выдачу.
  void setStepDone(String questId, String stepId, bool done) {
    _editActive((c) {
      final quest = c.quests.where((q) => q.id == questId).firstOrNull;
      if (quest == null) return c;
      final step = quest.steps.where((s) => s.id == stepId).firstOrNull;
      if (step == null || step.done == done) return c;
      var characters = c.characters;
      final granted = <String, int>{};
      if (done) {
        characters = [
          for (var i = 0; i < c.characters.length; i++)
            () {
              final ch = c.characters[i];
              final share = step.splitEqual
                  ? engine.partyXpShare(step.rewardXp, c.characters.length, i)
                  : step.rewardXp;
              if (share <= 0) return ch;
              granted[ch.id] = share;
              return engine.applyXp(
                ch,
                share,
                'Этап «${step.title}»',
                c.levelMode,
              );
            }(),
        ];
      } else {
        characters = [
          for (final ch in c.characters)
            if ((step.grantedXp[ch.id] ?? 0) > 0)
              engine.applyXp(
                ch,
                -step.grantedXp[ch.id]!,
                'Отмена этапа «${step.title}»',
                c.levelMode,
              )
            else
              ch,
        ];
      }
      final text = done
          ? 'Этап «${step.title}» выполнен: +${step.rewardXp} опыта'
                '${step.splitEqual ? ' поровну' : ' каждому'}'
          : 'Отмена этапа «${step.title}»: опыт откатан';
      return c.copyWith(
        characters: characters,
        quests: [
          for (final q in c.quests)
            q.id == questId
                ? q.copyWith(
                    steps: [
                      for (final s in q.steps)
                        s.id == stepId
                            ? s.copyWith(
                                done: done,
                                grantedXp: done ? granted : const {},
                              )
                            : s,
                    ],
                  )
                : q,
        ],
        log: [
          ...c.log,
          CampaignLogEntry(
            id: newId(),
            at: DateTime.now(),
            kind: LogKind.quest,
            text: text,
          ),
        ],
      );
    });
  }

  /// Выдаёт награды квеста один раз: опыт группе, золото и предметы в казну.
  /// Выдача пишется одной операцией казны (kind reward, со ссылкой на квест).
  void grantQuestRewards(Quest quest, {required String questTitle}) {
    if (quest.rewardsGranted) return;
    final counts = <String, int>{};
    for (final item in quest.rewardItems) {
      counts[item] = (counts[item] ?? 0) + 1;
    }
    _editActive((c) {
      final granted = <String, int>{};
      final characters = <Character>[];
      for (var i = 0; i < c.characters.length; i++) {
        final ch = c.characters[i];
        final share = quest.splitEqual
            ? engine.partyXpShare(quest.rewardXp, c.characters.length, i)
            : quest.rewardXp;
        if (share > 0) {
          granted[ch.id] = share;
          characters.add(engine.applyXp(ch, share, questTitle, c.levelMode));
        } else {
          characters.add(ch);
        }
      }
      final reward = [
        if (quest.rewardXp > 0) '${quest.rewardXp} XP',
        if (quest.rewardGold > 0) '${quest.rewardGold} зм',
        ...quest.rewardItems,
      ].join(', ');
      final next = c.copyWith(
        characters: characters,
        quests: [
          for (final q in c.quests)
            q.id == quest.id
                ? q.copyWith(rewardsGranted: true, grantedXp: granted)
                : q,
        ],
        log: [
          ...c.log,
          CampaignLogEntry(
            id: newId(),
            at: DateTime.now(),
            kind: LogKind.quest,
            text: 'Награды за «$questTitle»: ${reward.isEmpty ? '—' : reward}',
          ),
        ],
      );
      return _applyOp(
        next,
        TreasuryOperation(
          id: newId(),
          at: DateTime.now(),
          kind: TreasuryOpKind.reward,
          reason: 'Награда за квест «$questTitle»',
          goldDelta: quest.rewardGold,
          itemDeltas: counts,
          questId: quest.id,
        ),
      );
    });
  }

  /// Откат наград квеста: снимает начисленный опыт, золото и предметы
  /// именно этой выдачи. Записи журнала персонажей остаются.
  String? revertQuestRewards(Quest quest) {
    final campaign = activeCampaign;
    if (campaign == null) return null;
    final current = campaign.quests.firstWhere(
      (q) => q.id == quest.id,
      orElse: () => quest,
    );
    if (!current.rewardsGranted) return null;
    final rewardOps = [
      for (final o in campaign.treasuryOps)
        if (o.kind == TreasuryOpKind.reward &&
            o.questId == current.id &&
            o.reversedBy == null)
          o,
    ];
    final rewardOp = rewardOps.isEmpty ? null : rewardOps.last;
    final goldDelta = -(rewardOp?.goldDelta ?? current.rewardGold);
    final itemDeltas = <String, int>{};
    if (rewardOp != null) {
      rewardOp.itemDeltas.forEach((ref, qty) => itemDeltas[ref] = -qty);
    } else {
      for (final item in current.rewardItems) {
        itemDeltas[item] = (itemDeltas[item] ?? 0) - 1;
      }
    }
    final shortage = treasuryShortage(
      campaign,
      goldDelta: goldDelta,
      itemDeltas: itemDeltas,
    );
    if (shortage != null) return shortage;
    final reverseId = newId();
    _editActive((c) {
      final characters = [
        for (final ch in c.characters)
          if ((current.grantedXp[ch.id] ?? 0) > 0)
            engine.applyXp(
              ch,
              -current.grantedXp[ch.id]!,
              'Отмена наград: ${current.title}',
              c.levelMode,
            )
          else
            ch,
      ];
      final next = c.copyWith(
        characters: characters,
        quests: [
          for (final q in c.quests)
            q.id == current.id
                ? q.copyWith(rewardsGranted: false, grantedXp: const {})
                : q,
        ],
        log: [
          ...c.log,
          CampaignLogEntry(
            id: newId(),
            at: DateTime.now(),
            kind: LogKind.quest,
            text: 'Отмена наград: ${current.title}',
          ),
        ],
      );
      final applied = _applyOp(
        next,
        TreasuryOperation(
          id: reverseId,
          at: DateTime.now(),
          kind: TreasuryOpKind.reverse,
          reason: 'Отмена наград: ${current.title}',
          goldDelta: goldDelta,
          itemDeltas: itemDeltas,
          questId: current.id,
          reverses: rewardOp?.id,
        ),
      );
      if (rewardOp == null) return applied;
      return applied.copyWith(
        treasuryOps: [
          for (final o in applied.treasuryOps)
            o.id == rewardOp.id ? o.copyWith(reversedBy: reverseId) : o,
        ],
      );
    });
    return null;
  }

  /// Отмена операции казны откатом. Награда квеста отменяется через квест.
  /// Возвращает сообщение об ошибке или null.
  String? undoTreasuryOp(String opId) {
    final campaign = activeCampaign;
    if (campaign == null) return null;
    final op = campaign.treasuryOps.where((o) => o.id == opId).firstOrNull;
    if (op == null) return null;
    if (op.reversedBy != null || op.kind == TreasuryOpKind.reverse) {
      return 'Операция уже отменена';
    }
    if (op.kind == TreasuryOpKind.reward && op.questId != null) {
      final quest = campaign.quests
          .where((q) => q.id == op.questId)
          .firstOrNull;
      if (quest == null) return 'Квест не найден';
      return revertQuestRewards(quest);
    }
    final itemDeltas = _negated(op.itemDeltas);
    final shortage = treasuryShortage(
      campaign,
      goldDelta: -op.goldDelta,
      itemDeltas: itemDeltas,
    );
    if (shortage != null) return shortage;
    final reverseId = newId();
    _editActive((c) {
      final applied = _applyOp(
        c,
        TreasuryOperation(
          id: reverseId,
          at: DateTime.now(),
          kind: TreasuryOpKind.reverse,
          reason: 'Отмена: ${op.reason}',
          goldDelta: -op.goldDelta,
          itemDeltas: itemDeltas,
          reverses: op.id,
        ),
      );
      return applied.copyWith(
        treasuryOps: [
          for (final o in applied.treasuryOps)
            o.id == op.id ? o.copyWith(reversedBy: reverseId) : o,
        ],
      );
    });
    return null;
  }

  // Бой

  void _editBattle(BattleState Function(BattleState) edit) {
    _editActive((c) => c.copyWith(battle: edit(c.battle)));
  }

  void addCombatant(Combatant combatant) {
    _editBattle((b) => b.copyWith(combatants: [...b.combatants, combatant]));
  }

  /// Бой из блока доски: враги блока заменяют прежних, персонажи остаются.
  void loadBattleFromBlock(List<Combatant> enemies, {String? blockTitle}) {
    _editBattle((b) {
      final updated = b.copyWith(
        combatants: [
          for (final c in b.combatants)
            if (c.isPlayer) c,
          ...enemies,
        ],
        round: 0,
        clearCurrent: true,
        sourceTitle: blockTitle,
        clearSource: blockTitle == null,
      );
      return updated.withLog('Состав из блока: ${enemies.length}');
    });
  }

  void updateCombatant(Combatant combatant) {
    _editBattle(
      (b) => b.copyWith(
        combatants: [
          for (final x in b.combatants) x.id == combatant.id ? combatant : x,
        ],
      ),
    );
  }

  void removeCombatant(String combatantId) {
    _editBattle((b) {
      final rest = [
        for (final x in b.combatants)
          if (x.id != combatantId) x,
      ];
      final wasCurrent = b.currentId == combatantId;
      final order = engine.initiativeOrder(rest);
      return b.copyWith(
        combatants: rest,
        currentId: wasCurrent
            ? (order.isEmpty ? null : order.first.id)
            : b.currentId,
        clearCurrent: wasCurrent && order.isEmpty,
      );
    });
  }

  void setHp(String combatantId, int hp) {
    _editBattle(
      (b) => b.copyWith(
        combatants: [
          for (final x in b.combatants)
            x.id == combatantId
                ? x.copyWith(hp: engine.clampHp(hp, x.maxHp))
                : x,
        ],
      ),
    );
  }

  void setInitiative(String combatantId, int? value) {
    _editBattle(
      (b) => b.copyWith(
        combatants: [
          for (final x in b.combatants)
            x.id == combatantId
                ? x.copyWith(initiative: value, clearInitiative: value == null)
                : x,
        ],
      ),
    );
  }

  /// Бросает инициативу всем участникам (d20 + модификатор).
  void rollAllInitiative(math.Random random) {
    _editBattle(
      (b) => b.copyWith(
        combatants: [
          for (final x in b.combatants)
            x.copyWith(initiative: engine.rollInitiative(random, x.initMod)),
        ],
      ),
    );
  }

  /// Начинает бой с первого участника по инициативе, раунд 1.
  void startBattle() {
    _editBattle((b) {
      final order = engine.initiativeOrder(b.combatants);
      if (order.isEmpty) return b;
      final updated = b.copyWith(round: 1, currentId: order.first.id);
      return updated.withLog('Начало боя, раунд 1');
    });
  }

  void nextBattleTurn() {
    _editBattle((b) {
      if (!b.started) return b;
      final next = engine.nextTurn(b);
      final updated = b.copyWith(
        currentId: next.id,
        clearCurrent: next.id == null,
        round: next.wrapped ? b.round + 1 : b.round,
      );
      final who = [
        for (final c in b.combatants)
          if (c.id == next.id) c.name,
      ];
      return who.isEmpty ? updated : updated.withLog('Ход: ${who.first}');
    });
  }

  /// Завершает бой: сбрасывает раунд и текущий ход, участников оставляет.
  void endBattle() {
    _editBattle((b) => b.copyWith(round: 0, clearCurrent: true));
  }

  /// Очищает поле боя полностью.
  void clearBattle() {
    _editActive((c) => c.copyWith(battle: const BattleState()));
  }

  /// Ставит участника в клетку (x, y) или снимает с поля, если x или y null.
  void placeCombatant(String combatantId, int? x, int? y) {
    _editBattle(
      (b) => b.copyWith(
        combatants: [
          for (final c in b.combatants)
            c.id == combatantId
                ? (x == null || y == null
                      ? c.copyWith(clearPosition: true)
                      : c.copyWith(x: x, y: y))
                : c,
        ],
      ),
    );
  }

  void setBattleGrid({int? cols, int? rows, int? cellFeet}) {
    _editBattle(
      (b) => b.copyWith(
        cols: cols ?? b.cols,
        rows: rows ?? b.rows,
        cellFeet: cellFeet ?? b.cellFeet,
      ),
    );
  }

  // Карта

  /// Карта выбранной вкладки: глобальная (null) или локация.
  CampaignMap mapFor(Campaign campaign, String? locationId) {
    if (locationId == null) return campaign.map;
    for (final l in campaign.locations) {
      if (l.id == locationId) return l.map;
    }
    return campaign.map;
  }

  void updateMap(CampaignMap map, {String? locationId}) {
    _editActive(
      (c) => locationId == null
          ? c.copyWith(map: map)
          : c.copyWith(
              locations: [
                for (final l in c.locations)
                  l.id == locationId ? l.copyWith(map: map) : l,
              ],
            ),
    );
  }

  /// Задаёт картинку карты. Прежний файл удаляется, если он заменён.
  /// Переключатель «Подогнать под сетку».
  void setMapFit(bool fit, {String? locationId}) {
    final campaign = activeCampaign;
    if (campaign == null) return;
    final map = mapFor(campaign, locationId);
    updateMap(map.copyWith(fitToGrid: fit), locationId: locationId);
  }

  void setMapImage(String? ref, {String? locationId}) {
    final campaign = activeCampaign;
    final old = campaign == null ? null : mapFor(campaign, locationId).imageRef;
    if (old != null && old != ref) ImageStore.delete(old);
    updateMap(
      ref == null
          ? mapFor(campaign!, locationId).copyWith(clearImage: true)
          : mapFor(campaign!, locationId).copyWith(imageRef: ref),
      locationId: locationId,
    );
  }

  /// Новая локация; возвращает её id.
  String addLocation(String name) {
    final id = newId();
    _editActive(
      (c) => c.copyWith(
        locations: [
          ...c.locations,
          MapLocation(id: id, name: name),
        ],
      ),
    );
    return id;
  }

  void renameLocation(String locationId, String name) {
    _editActive(
      (c) => c.copyWith(
        locations: [
          for (final l in c.locations)
            l.id == locationId ? l.copyWith(name: name) : l,
        ],
      ),
    );
  }

  void removeLocation(String locationId) {
    _editActive(
      (c) => c.copyWith(
        locations: [
          for (final l in c.locations)
            if (l.id != locationId) l,
        ],
      ),
    );
  }

  /// Фон поля боя: картинка за сеткой.
  void setBattleBackground(String? ref) {
    final old = activeCampaign?.battle.backgroundRef;
    if (old != null && old != ref) ImageStore.delete(old);
    _editBattle(
      (b) => ref == null
          ? b.copyWith(clearBackground: true)
          : b.copyWith(backgroundRef: ref),
    );
  }

  // Заметки

  void saveNote(Note note) {
    _editActive((c) {
      final exists = c.notes.any((n) => n.id == note.id);
      return c.copyWith(
        notes: exists
            ? [for (final n in c.notes) n.id == note.id ? note : n]
            : [...c.notes, note],
      );
    });
  }

  void deleteNote(String noteId) {
    _editActive(
      (c) => c.copyWith(
        notes: [
          for (final n in c.notes)
            if (n.id != noteId) n,
        ],
      ),
    );
  }

  // Сюжетная доска

  void savePlot(PlotBoard plot) {
    _editActive((c) => c.copyWith(plot: plot));
  }

  // Заготовки энкаунтеров

  void saveTemplate(EncounterTemplate template) {
    _editActive((c) {
      final exists = c.templates.any((t) => t.id == template.id);
      return c.copyWith(
        templates: exists
            ? [for (final t in c.templates) t.id == template.id ? template : t]
            : [...c.templates, template],
      );
    });
  }

  void deleteTemplate(String templateId) {
    _editActive(
      (c) => c.copyWith(
        templates: [
          for (final t in c.templates)
            if (t.id != templateId) t,
        ],
      ),
    );
  }
}
