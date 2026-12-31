import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../bestiary.dart';
import '../store.dart';
import '../widgets.dart';
import 'discover_pages.dart';
import 'encounter_pages.dart';
import 'favorite_button.dart';
import 'items_view.dart';
import 'monster_page.dart';

/// Вкладка «Библиотека»: бестиарий, справочник предметов и заготовки.
class LibraryTab extends StatelessWidget {
  const LibraryTab({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'Библиотека', 'Library')),
          actions: [
            IconButton(
              tooltip: tr(
                context,
                'Избранное и недавние',
                'Favorites and recent',
              ),
              icon: const Icon(Icons.star_outline),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FavoritesPage(store: store),
                ),
              ),
            ),
            IconButton(
              tooltip: tr(context, 'Поиск', 'Search'),
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SearchPage(store: store),
                ),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: tr(context, 'Бестиарий', 'Bestiary')),
              Tab(text: tr(context, 'Предметы', 'Items')),
              Tab(text: tr(context, 'Заготовки', 'Templates')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            MonstersView(store: store),
            ItemsView(store: store),
            TemplatesView(store: store),
          ],
        ),
      ),
    );
  }
}

/// Бестиарий SRD 2014: поиск, категории и список существ.
class MonstersView extends StatefulWidget {
  const MonstersView({super.key, required this.store});

  final AppStore store;

  @override
  State<MonstersView> createState() => _MonstersViewState();
}

class _MonstersViewState extends State<MonstersView> {
  late final Future<List<Monster>> _bestiary = loadBestiary(rootBundle);
  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Monster>>(
      future: _bestiary,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.error_outline,
            message: tr(context, 'Не удалось загрузить', 'Failed to load'),
          );
        }
        final all = snapshot.data;
        if (all == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final visible = _filter(all);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(appGap, appGap, appGap, 0),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: tr(context, 'Поиск существ', 'Search monsters'),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(appGap),
              child: Row(
                children: [
                  for (final entry in _categories.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          tr(context, entry.value.$1, entry.value.$2),
                        ),
                        selected: _category == entry.key,
                        onSelected: (_) => setState(() {
                          _category = _category == entry.key ? null : entry.key;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      message: tr(
                        context,
                        'Ничего не найдено',
                        'Nothing found',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        appGap,
                        0,
                        appGap,
                        appGap,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final monster = visible[index];
                        return _MonsterTile(
                          key: ValueKey(monster.id),
                          monster: monster,
                          store: widget.store,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  static const Map<String, (String, String)> _categories = {
    'humanoid': ('Гуманоиды', 'Humanoids'),
    'beast': ('Звери', 'Beasts'),
    'undead': ('Нежить', 'Undead'),
    'dragon': ('Драконы', 'Dragons'),
    'monster': ('Монстры', 'Monsters'),
  };

  List<Monster> _filter(List<Monster> all) {
    final q = _query.trim().toLowerCase();
    return [
      for (final m in all)
        if ((_category == null || m.category == _category) &&
            (q.isEmpty ||
                m.name.toLowerCase().contains(q) ||
                m.nameRu.toLowerCase().contains(q)))
          m,
    ];
  }
}

class _MonsterTile extends StatelessWidget {
  const _MonsterTile({super.key, required this.monster, required this.store});

  final Monster monster;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ru = monsterRuFor(context, monster);
    final speed = ru != null && ru.speed.isNotEmpty
        ? ru.speed
        : monster.speed.values.isEmpty
        ? '—'
        : monster.speed.entries
              .map((e) => '${e.key == 'walk' ? '' : '${e.key} '}${e.value}')
              .join(', ');
    return AppCard(
      onTap: () {
        store.addRecent(monsterKey(monster.id));
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MonsterPage(monster: monster, store: store),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  monsterName(context, monster),
                  style: textTheme.titleSmall,
                ),
              ),
              Text(
                '${tr(context, 'ПО', 'CR')} ${crLabel(monster.cr)}',
                style: textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${sizeLabel(context, monster.size)} '
            '${typeLabel(context, monster.type)} · '
            '${tr(context, 'КД', 'AC')} ${monster.ac} · '
            '${tr(context, 'ХП', 'HP')} ${monster.hp} · $speed',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
