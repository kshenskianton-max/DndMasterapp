import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'group_pages.dart';
import 'note_pages.dart';
import 'automation_pages.dart';
import 'discover_pages.dart';
import 'quest_pages.dart';
import 'settings_page.dart';
import 'battle_hub.dart';
import 'plot_pages.dart';

/// Вкладка «Кампания»: выбранная кампания, группа, квесты и заметки.
class CampaignTab extends StatelessWidget {
  const CampaignTab({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final campaign = store.activeCampaign;
        return Scaffold(
          appBar: AppBar(
            title: Text(campaign?.name ?? tr(context, 'Кампании', 'Campaigns')),
            actions: [
              IconButton(
                tooltip: tr(context, 'Поиск', 'Search'),
                icon: const Icon(Icons.search),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SearchPage(store: store),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Настройки', 'Settings'),
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsPage(store: store),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Все кампании', 'All campaigns'),
                icon: const Icon(Icons.collections_bookmark_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CampaignsPage(store: store),
                  ),
                ),
              ),
            ],
          ),
          body: campaign == null
              ? EmptyState(
                  icon: Icons.auto_stories_outlined,
                  message: tr(
                    context,
                    'Создайте первую кампанию',
                    'Create your first campaign',
                  ),
                  actionLabel: tr(
                    context,
                    'Создать кампанию',
                    'Create campaign',
                  ),
                  onAction: () => createCampaignWithPrompt(context, store),
                )
              : _CampaignBody(store: store, campaign: campaign),
        );
      },
    );
  }
}

/// Создание кампании по названию. Возвращает true, если создана.
Future<bool> createCampaignWithPrompt(
  BuildContext context,
  AppStore store,
) async {
  final name = await promptText(
    context,
    title: tr(context, 'Новая кампания', 'New campaign'),
    label: tr(context, 'Название', 'Name'),
  );
  if (name == null || name.isEmpty) return false;
  store.createCampaign(name);
  return true;
}

class _CampaignBody extends StatelessWidget {
  const _CampaignBody({required this.store, required this.campaign});

  final AppStore store;
  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final active = campaign.quests
        .where((q) => q.status == QuestStatus.active)
        .length;
    return ListView(
      padding: const EdgeInsets.all(appGap),
      children: [
        AppCard(
          onTap: () => _editName(context),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(campaign.name, style: textTheme.titleMedium),
                    if (campaign.description.isNotEmpty)
                      Text(campaign.description, style: textTheme.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Описание', 'Description'),
                icon: const Icon(Icons.edit_note),
                onPressed: () => _editDescription(context),
              ),
            ],
          ),
        ),
        _BoardPreview(store: store, campaign: campaign),
        const SizedBox(height: appGap),
        _CurrentQuest(store: store, campaign: campaign),
        const SizedBox(height: appGap),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => QuestsPage(store: store)),
          ),
          child: Row(
            children: [
              const Icon(Icons.flag_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'Квесты · активных $active из ${campaign.quests.length}',
                    'Quests · $active of ${campaign.quests.length} active',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => BattleHubTab(store: store)),
          ),
          child: Row(
            children: [
              const Icon(Icons.casino_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'Бой · участников ${campaign.battle.combatants.length}',
                    'Battle · ${campaign.battle.combatants.length} combatants',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => NotesPage(store: store)),
          ),
          child: Row(
            children: [
              const Icon(Icons.edit_note_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'Заметки · карточек ${campaign.notes.length}',
                    'Notes · ${campaign.notes.length} cards',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        const SizedBox(height: appGap),
        SegmentedButton<LevelMode>(
          segments: [
            ButtonSegment<LevelMode>(
              value: LevelMode.xp,
              label: Text(levelModeLabel(context, LevelMode.xp)),
            ),
            ButtonSegment<LevelMode>(
              value: LevelMode.milestone,
              label: Text(levelModeLabel(context, LevelMode.milestone)),
            ),
          ],
          selected: {campaign.levelMode},
          onSelectionChanged: (selection) =>
              store.setLevelMode(selection.first),
        ),
        SectionTitle(
          title: tr(context, 'Группа', 'Party'),
          actions: [
            IconButton(
              tooltip: tr(context, 'Опыт группе', 'Group XP'),
              icon: const Icon(Icons.groups_outlined),
              onPressed: campaign.characters.isEmpty
                  ? null
                  : () => _groupXp(context),
            ),
            IconButton(
              tooltip: tr(context, 'Добавить персонажа', 'Add character'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CharacterEditPage(store: store),
                ),
              ),
            ),
          ],
        ),
        if (campaign.characters.isEmpty)
          HintText(tr(context, 'Персонажей пока нет', 'No characters yet')),
        for (final character in campaign.characters)
          _CharacterCard(
            store: store,
            character: character,
            mode: campaign.levelMode,
          ),
        SectionTitle(title: tr(context, 'Сюжет', 'Story')),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PlotBoardPage(store: store),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.hub_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'Сюжетная доска: блоков ${campaign.plot.blocks.length}',
                    'Plot board: blocks ${campaign.plot.blocks.length}',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        SectionTitle(title: tr(context, 'Мастеру', 'For the DM')),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => GeneratorsPage(store: store),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_outlined),
              const SizedBox(width: appGap),
              Expanded(child: Text(tr(context, 'Генераторы', 'Generators'))),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CampaignLogPage(store: store),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'Казна: ${campaign.gold} зм',
                    'Treasury: ${campaign.gold} gp',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CampaignHistoryPage(store: store),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'История кампании: ${campaign.log.length}',
                    'Campaign history: ${campaign.log.length}',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        SectionTitle(title: tr(context, 'Заметки', 'Notes')),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => NotesPage(store: store)),
          ),
          child: Row(
            children: [
              const Icon(Icons.sticky_note_2_outlined),
              const SizedBox(width: appGap),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'Заметок: ${campaign.notes.length}',
                    'Notes: ${campaign.notes.length}',
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editName(BuildContext context) async {
    final name = await promptText(
      context,
      title: tr(context, 'Название кампании', 'Campaign name'),
      label: tr(context, 'Название', 'Name'),
      initial: campaign.name,
    );
    if (name == null || name.isEmpty) return;
    store.renameCampaign(campaign.id, name, campaign.description);
  }

  Future<void> _editDescription(BuildContext context) async {
    final text = await promptText(
      context,
      title: tr(context, 'Описание', 'Description'),
      label: tr(context, 'Описание', 'Description'),
      initial: campaign.description,
      multiline: true,
    );
    if (text == null) return;
    store.renameCampaign(campaign.id, campaign.name, text);
  }

  Future<void> _groupXp(BuildContext context) async {
    final change = await showXpDialog(
      context,
      title: tr(context, 'Опыт всей группе', 'XP for the whole party'),
    );
    if (change == null) return;
    store.applyXpToGroup(change.amount, change.reason);
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({
    required this.store,
    required this.character,
    required this.mode,
  });

  final AppStore store;
  final Character character;
  final LevelMode mode;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final next = xpToNextLevel(character);
    final String details;
    if (mode == LevelMode.xp) {
      details = next == null
          ? tr(context, 'Максимальный уровень', 'Max level')
          : tr(
              context,
              'До следующего уровня: $next XP',
              'To next level: $next XP',
            );
    } else {
      details = tr(context, 'Уровень назначает Мастер', 'Level set by DM');
    }
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              CharacterPage(store: store, characterId: character.id),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(character.name, style: textTheme.titleSmall),
              ),
              Text(
                '${classLabel(context, character.classKey)} · '
                '${tr(context, 'ур.', 'lvl')} ${character.level}',
                style: textTheme.bodySmall,
              ),
              IconButton(
                tooltip: tr(context, 'Опыт', 'XP'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _quickXp(context),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (mode == LevelMode.xp)
            LinearProgressIndicator(value: xpProgress(character)),
          const SizedBox(height: 4),
          Text('${character.xp} XP · $details', style: textTheme.bodySmall),
        ],
      ),
    );
  }

  Future<void> _quickXp(BuildContext context) async {
    final change = await showXpDialog(
      context,
      title: tr(context, 'Опыт: ${character.name}', 'XP: ${character.name}'),
    );
    if (change == null) return;
    store.applyXp(character.id, change.amount, change.reason);
  }
}

/// Список кампаний: выбор активной, создание и удаление.
class CampaignsPage extends StatelessWidget {
  const CampaignsPage({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final campaigns = store.campaigns;
        return Scaffold(
          appBar: AppBar(title: Text(tr(context, 'Кампании', 'Campaigns'))),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'Новая', 'New')),
            onPressed: () => createCampaignWithPrompt(context, store),
          ),
          body: campaigns.isEmpty
              ? EmptyState(
                  icon: Icons.auto_stories_outlined,
                  message: tr(context, 'Кампаний пока нет', 'No campaigns yet'),
                )
              : ListView(
                  padding: const EdgeInsets.all(appGap),
                  children: [
                    for (final campaign in campaigns)
                      AppCard(
                        onTap: () {
                          store.setActiveCampaign(campaign.id);
                          Navigator.of(context).maybePop();
                        },
                        child: Row(
                          children: [
                            Icon(
                              campaign.id == store.activeCampaignId
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                            ),
                            const SizedBox(width: appGap),
                            Expanded(child: Text(campaign.name)),
                            IconButton(
                              tooltip: tr(context, 'Удалить', 'Delete'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(
                                context,
                                campaign.id,
                                campaign.name,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String campaignId,
    String name,
  ) async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить кампанию?', 'Delete campaign?'),
      message: tr(
        context,
        '«$name» и все её данные будут удалены без возможности восстановления.',
        '"$name" and all its data will be deleted permanently.',
      ),
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (ok) store.deleteCampaign(campaignId);
  }
}

/// Мини-превью сюжетной доски: блоки масштабируются в рамку.
class _BoardPreview extends StatelessWidget {
  const _BoardPreview({required this.store, required this.campaign});

  final AppStore store;
  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final blocks = campaign.plot.blocks;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => PlotBoardPage(store: store)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(context, 'СЮЖЕТНАЯ ДОСКА', 'PLOT BOARD'),
            style: textTheme.labelSmall,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: blocks.isEmpty
                ? Center(
                    child: Text(
                      tr(
                        context,
                        'Добавьте первый блок',
                        'Add the first block',
                      ),
                      style: textTheme.bodySmall,
                    ),
                  )
                : Builder(
                    builder: (context) {
                      var minX = double.infinity;
                      var minY = double.infinity;
                      var maxX = -double.infinity;
                      var maxY = -double.infinity;
                      for (final b in blocks) {
                        minX = b.x < minX ? b.x : minX;
                        minY = b.y < minY ? b.y : minY;
                        maxX = b.x + 180 > maxX ? b.x + 180 : maxX;
                        maxY = b.y + 110 > maxY ? b.y + 110 : maxY;
                      }
                      final scale = [
                        // Ширина превью: экран 360 минус поля карточек.
                        300 / (maxX - minX),
                        120 / (maxY - minY),
                      ].reduce((a, b) => a < b ? a : b);
                      return Stack(
                        children: [
                          for (final b in blocks)
                            Positioned(
                              left: (b.x - minX) * scale,
                              top: (b.y - minY) * scale,
                              child: Container(
                                width: 180 * scale,
                                height: 110 * scale,
                                padding: const EdgeInsets.fromLTRB(6, 4, 4, 2),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border(
                                    left: BorderSide(
                                      color: EsColors
                                          .labelPalette[b.color.clamp(0, 5)],
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  b.title.isEmpty
                                      ? tr(context, 'Без названия', 'Untitled')
                                      : b.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              context,
              '${blocks.length} блоков · открыть',
              '${blocks.length} blocks · open',
            ),
            style: textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

/// Текущий квест: первый активный, прогресс по этапам.
class _CurrentQuest extends StatelessWidget {
  const _CurrentQuest({required this.store, required this.campaign});

  final AppStore store;
  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final quest = campaign.quests
        .where((q) => q.status == QuestStatus.active)
        .firstOrNull;
    if (quest == null) {
      return AppCard(
        child: Text(
          tr(context, 'Активных квестов нет', 'No active quests'),
          style: textTheme.bodySmall,
        ),
      );
    }
    final total = quest.steps.length;
    final done = quest.steps.where((s) => s.done).length;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuestEditPage(store: store, quest: quest),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(context, 'ТЕКУЩИЙ КВЕСТ', 'CURRENT QUEST'),
            style: textTheme.labelSmall,
          ),
          const SizedBox(height: 6),
          Text(quest.title, style: textTheme.titleSmall),
          if (total > 0) ...[
            const SizedBox(height: 8),
            Text(
              tr(context, 'Этап $done из $total', 'Step $done of $total'),
              style: textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: done / total),
          ],
        ],
      ),
    );
  }
}
