import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart' as engine;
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
    final value = code == 'en' || code == 'ru' ? code : 'system';
    _commit(_data.copyWith(language: value));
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

  // Карта

  void updateMap(CampaignMap map) {
    _editActive((c) => c.copyWith(map: map));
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
