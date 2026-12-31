import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../items.dart';
import '../store.dart';
import '../widgets.dart';
import 'favorite_button.dart';
import 'items_view.dart';
import 'monster_page.dart';

/// Нормализация для поиска: регистр не важен, «ё» равна «е».
String normalizeQuery(String value) =>
    value.toLowerCase().replaceAll('ё', 'е').trim();

bool matchesQuery(String text, String query) {
  final q = normalizeQuery(query);
  if (q.isEmpty) return false;
  return normalizeQuery(text).contains(q);
}

/// Открывает страницу существа с учётом недавних.
void openMonster(BuildContext context, AppStore store, Monster monster) {
  store.addRecent(monsterKey(monster.id));
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MonsterPage(monster: monster, store: store),
    ),
  );
}

/// Открывает страницу предмета с учётом недавних.
void openItem(BuildContext context, AppStore store, SrdItem item) {
  store.addRecent(itemKey(item.id));
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ItemPage(item: item, store: store),
    ),
  );
}

Future<void> _showText(BuildContext context, String title, String body) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(body.isEmpty ? '—' : body)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(tr(ctx, 'Закрыть', 'Close')),
        ),
      ],
    ),
  );
}

/// Один результат поиска.
class _Hit {
  const _Hit({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String category;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

/// Поиск по справочнику и по данным текущей кампании.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.store});

  final AppStore store;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  late final Future<List<Monster>> _monsters = loadBestiary(rootBundle);
  late final Future<List<SrdItem>> _items = loadItems(rootBundle);
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_Hit> _campaignHits(BuildContext context, String q) {
    final campaign = widget.store.activeCampaign;
    if (campaign == null) return const [];
    final hits = <_Hit>[];
    void add(String category, String title, String body) {
      if (!matchesQuery('$title $body', q)) return;
      hits.add(
        _Hit(
          category: category,
          title: title,
          subtitle: body.length > 90 ? '${body.substring(0, 90)}…' : body,
          onTap: () => _showText(context, title, body),
        ),
      );
    }

    for (final quest in campaign.quests) {
      add(
        tr(context, 'Квест', 'Quest'),
        quest.title,
        '${quest.description} ${quest.location}',
      );
    }
    for (final note in campaign.notes) {
      add(tr(context, 'Заметка', 'Note'), note.title, note.body);
    }
    for (final ch in campaign.characters) {
      add(tr(context, 'Персонаж', 'Character'), ch.name, '');
    }
    for (final block in campaign.plot.blocks) {
      add(tr(context, 'Сюжет', 'Plot'), block.title, block.text);
    }
    for (final t in campaign.templates) {
      add(tr(context, 'Заготовка', 'Template'), t.name, t.notes);
    }
    for (final entry in campaign.log) {
      add(tr(context, 'Журнал', 'Log'), entry.text, '');
    }
    return hits;
  }

  @override
  Widget build(BuildContext context) {
    final q = _query;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: tr(
              context,
              'Поиск по всему приложению',
              'Search everything',
            ),
            border: InputBorder.none,
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
      ),
      body: FutureBuilder<List<Monster>>(
        future: _monsters,
        builder: (context, monstersSnap) {
          return FutureBuilder<List<SrdItem>>(
            future: _items,
            builder: (context, itemsSnap) {
              if (normalizeQuery(q).isEmpty) {
                return EmptyState(
                  icon: Icons.search,
                  message: tr(
                    context,
                    'Введите название существа, предмета, квеста или заметки',
                    'Type a creature, item, quest or note name',
                  ),
                );
              }
              final hits = <_Hit>[
                for (final m in monstersSnap.data ?? const <Monster>[])
                  if (matchesQuery('${m.name} ${m.nameRu}', q))
                    _Hit(
                      category: tr(context, 'Существо', 'Creature'),
                      title: monsterName(context, m),
                      subtitle: 'CR ${m.cr}',
                      onTap: () => openMonster(context, widget.store, m),
                    ),
                for (final item in itemsSnap.data ?? const <SrdItem>[])
                  if (matchesQuery('${item.name} ${item.nameRu}', q))
                    _Hit(
                      category: tr(context, 'Предмет', 'Item'),
                      title: item.title(isRu(context)),
                      subtitle: itemSubLabel(context, item.sub),
                      onTap: () => openItem(context, widget.store, item),
                    ),
                ..._campaignHits(context, q),
              ];
              if (hits.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off,
                  message: tr(context, 'Ничего не найдено', 'Nothing found'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(appGap),
                itemCount: hits.length,
                itemBuilder: (context, index) {
                  final hit = hits[index];
                  return AppCard(
                    onTap: hit.onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HintText(hit.category),
                        Text(
                          hit.title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        if (hit.subtitle.isNotEmpty)
                          Text(
                            hit.subtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

/// Избранное и недавние существа и предметы.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key, required this.store});

  final AppStore store;

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late final Future<List<Monster>> _monsters = loadBestiary(rootBundle);
  late final Future<List<SrdItem>> _items = loadItems(rootBundle);

  Widget _section(
    BuildContext context,
    String title,
    List<String> keys,
    List<Monster> monsters,
    List<SrdItem> items,
  ) {
    final rows = <Widget>[];
    for (final key in keys) {
      final id = key.substring(2);
      if (key.startsWith('m:')) {
        for (final m in monsters) {
          if (m.id == id) {
            rows.add(
              AppCard(
                onTap: () => openMonster(context, widget.store, m),
                child: Text(monsterName(context, m)),
              ),
            );
          }
        }
      } else if (key.startsWith('i:')) {
        for (final item in items) {
          if (item.id == id) {
            rows.add(
              AppCard(
                onTap: () => openItem(context, widget.store, item),
                child: Text(item.title(isRu(context))),
              ),
            );
          }
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title: title),
        if (rows.isEmpty) HintText(tr(context, 'Пусто', 'Empty')),
        ...rows,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(context, 'Избранное', 'Favorites'))),
          body: FutureBuilder<List<Monster>>(
            future: _monsters,
            builder: (context, monstersSnap) {
              return FutureBuilder<List<SrdItem>>(
                future: _items,
                builder: (context, itemsSnap) {
                  final monsters = monstersSnap.data ?? const <Monster>[];
                  final items = itemsSnap.data ?? const <SrdItem>[];
                  return ListView(
                    padding: const EdgeInsets.all(appGap),
                    children: [
                      _section(
                        context,
                        tr(context, 'Избранное', 'Favorites'),
                        widget.store.favorites,
                        monsters,
                        items,
                      ),
                      _section(
                        context,
                        tr(context, 'Недавние', 'Recent'),
                        widget.store.recent,
                        monsters,
                        items,
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
