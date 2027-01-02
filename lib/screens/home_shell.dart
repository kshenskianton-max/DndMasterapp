import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../store.dart';
import '../widgets.dart';
import 'battle_hub.dart';
import 'campaign_tab.dart';
import 'library_tab.dart';
import 'map_tab.dart';
import 'note_pages.dart';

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
          NotesPage(store: widget.store),
          BattleHubTab(store: widget.store),
          MapTab(store: widget.store),
          LibraryTab(store: widget.store),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            label: tr(context, EsLabels.navCampaign, 'Campaign'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.edit_note_outlined),
            label: tr(context, EsLabels.navNotes, 'Notes'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.casino_outlined),
            label: tr(context, EsLabels.navBattle, 'Battle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            label: tr(context, EsLabels.navMap, 'Map'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_library_outlined),
            label: tr(context, EsLabels.navLibrary, 'Library'),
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
