import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../store.dart';
import '../widgets.dart';
import 'battle_pages.dart';

/// Вкладка «Бой»: энкаунтеры и поле боя в одном экране.
class BattleHubTab extends StatefulWidget {
  const BattleHubTab({super.key, required this.store});

  final AppStore store;

  @override
  State<BattleHubTab> createState() => _BattleHubTabState();
}

class _BattleHubTabState extends State<BattleHubTab> {
  int _part = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(EsLabels.battleScreen)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(appGap, appGap, appGap, 0),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  label: Text(tr(context, 'Энкаунтеры', 'Encounters')),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text(tr(context, 'Поле боя', 'Battlefield')),
                ),
              ],
              selected: {_part},
              onSelectionChanged: (s) => setState(() => _part = s.first),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _part,
              children: [
                EncountersTab(store: widget.store, embedded: true),
                BattlefieldTab(store: widget.store, embedded: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
