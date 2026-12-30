import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../widgets.dart';
import 'campaign_tab.dart';

/// Нижняя навигация из пяти разделов. Состояние разделов сохраняется
/// при переключении (IndexedStack).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final AppStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          CampaignTab(store: widget.store),
          PlaceholderTab(
            titleRu: 'Карта',
            titleEn: 'Map',
            stage: 2,
          ),
          PlaceholderTab(
            titleRu: 'Энкаунтеры',
            titleEn: 'Encounters',
            stage: 3,
          ),
          PlaceholderTab(
            titleRu: 'Поле боя',
            titleEn: 'Battlefield',
            stage: 4,
          ),
          PlaceholderTab(
            titleRu: 'Библиотека',
            titleEn: 'Library',
            stage: 2,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            label: tr(context, 'Кампания', 'Campaign'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            label: tr(context, 'Карта', 'Map'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.casino_outlined),
            label: tr(context, 'Энкаунтеры', 'Encounters'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_on),
            label: tr(context, 'Поле боя', 'Battle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_library_outlined),
            label: tr(context, 'Библиотека', 'Library'),
          ),
        ],
      ),
    );
  }
}

/// Заглушка раздела, который появится на указанном этапе.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({
    super.key,
    required this.titleRu,
    required this.titleEn,
    required this.stage,
  });

  final String titleRu;
  final String titleEn;
  final int stage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, titleRu, titleEn))),
      body: EmptyState(
        icon: Icons.construction_outlined,
        message: tr(
          context,
          'Раздел появится на этапе $stage',
          'This section arrives in stage $stage',
        ),
      ),
    );
  }
}
