import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

const double _blockW = 180;
const double _blockH = 110;
const double _canvasW = 2400;
const double _canvasH = 1800;

/// Порог прилипания краёв блоков, px.
const double _snapPx = 8;

PlotBoard _plotOf(AppStore store) =>
    store.activeCampaign?.plot ?? const PlotBoard();

double _clampD(double value, double max) {
  if (value < 0) return 0;
  return value > max ? max : value;
}

/// Сюжетная доска: блоки на холсте. Связь — прилипание краями (без линий).
class PlotBoardPage extends StatefulWidget {
  const PlotBoardPage({super.key, required this.store});

  final AppStore store;

  @override
  State<PlotBoardPage> createState() => _PlotBoardPageState();
}

class _PlotBoardPageState extends State<PlotBoardPage> {
  final TransformationController _zoom = TransformationController();
  bool _magnet = true;
  String? _dragId;
  Offset _dragPos = Offset.zero;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final campaign = widget.store.activeCampaign;
        if (campaign == null) {
          return Scaffold(
            appBar: AppBar(
              title: Text(tr(context, 'Сюжетная доска', 'Plot board')),
            ),
            body: EmptyState(
              icon: Icons.hub_outlined,
              message: tr(
                context,
                'Сначала создайте кампанию',
                'Create a campaign first',
              ),
            ),
          );
        }
        final plot = campaign.plot;
        final positions = <String, Offset>{
          for (final b in plot.blocks) b.id: Offset(b.x, b.y),
        };
        if (_dragId != null) positions[_dragId!] = _dragPos;
        final hint = tr(
          context,
          'Перетаскивайте блоки: соседние края прилипают. Нажмите блок, чтобы открыть его.',
          'Drag blocks: neighbouring edges snap together. Tap a block to open it.',
        );
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Сюжетная доска', 'Plot board')),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(appGap),
                child: HintText(hint),
              ),
              Expanded(
                child: InteractiveViewer(
                  transformationController: _zoom,
                  constrained: false,
                  minScale: 0.4,
                  maxScale: 2.5,
                  boundaryMargin: const EdgeInsets.all(200),
                  child: SizedBox(
                    width: _canvasW,
                    height: _canvasH,
                    child: Stack(
                      children: [
                        for (var i = 0; i < plot.blocks.length; i++)
                          Positioned(
                            left: positions[plot.blocks[i].id]!.dx,
                            top: positions[plot.blocks[i].id]!.dy,
                            child: _BlockCard(
                              number: i + 1,
                              block: plot.blocks[i],
                              onTap: () => _onBlockTap(plot.blocks[i]),
                              onPanStart: () => _startDrag(plot.blocks[i]),
                              onPanUpdate: (delta) =>
                                  _moveDrag(plot.blocks[i], delta),
                              onPanEnd: () => _endDrag(plot.blocks[i]),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(appGap, 0, appGap, appGap),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => _addBlock(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(tr(context, 'Блок', 'Block')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => setState(() => _magnet = !_magnet),
                        icon: Icon(
                          _magnet ? Icons.link : Icons.link_off,
                          size: 18,
                        ),
                        label: Text(tr(context, 'Магнит', 'Magnet')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: _renumber,
                        icon: const Icon(Icons.format_list_numbered, size: 18),
                        label: Text(tr(context, 'Порядок', 'Order')),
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

  /// Порядок по цепочке: от верхнего левого блока по связям; остальные — в конце.
  void _renumber() {
    final plot = _plotOf(widget.store);
    if (plot.blocks.isEmpty) return;
    final byId = {for (final b in plot.blocks) b.id: b};
    final sorted = [...plot.blocks]
      ..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
    final order = <String>[];
    final queue = <String>[sorted.first.id];
    while (queue.isNotEmpty) {
      final id = queue.removeAt(0);
      if (order.contains(id)) continue;
      order.add(id);
      for (final l in plot.links) {
        if (l.fromId == id) queue.add(l.toId);
        if (l.toId == id) queue.add(l.fromId);
      }
    }
    for (final b in sorted) {
      if (!order.contains(b.id)) order.add(b.id);
    }
    widget.store.savePlot(
      plot.copyWith(blocks: [for (final id in order) byId[id]!]),
    );
  }

  void _startDrag(PlotBlock block) {
    setState(() {
      _dragId = block.id;
      _dragPos = Offset(block.x, block.y);
    });
  }

  void _moveDrag(PlotBlock block, Offset delta) {
    if (_dragId != block.id) return;
    final scale = _zoom.value.getMaxScaleOnAxis();
    final raw = Offset(
      _clampD(_dragPos.dx + delta.dx / scale, _canvasW - _blockW),
      _clampD(_dragPos.dy + delta.dy / scale, _canvasH - _blockH),
    );
    setState(() {
      _dragPos = _magnet
          ? _snapped(block.id, raw, _plotOf(widget.store).blocks)
          : raw;
    });
  }

  void _endDrag(PlotBlock block) {
    if (_dragId != block.id) return;
    final plot = _plotOf(widget.store);
    final moved = block.copyWith(x: _dragPos.dx, y: _dragPos.dy);
    final blocks = [for (final b in plot.blocks) b.id == block.id ? moved : b];
    widget.store.savePlot(
      plot.copyWith(
        blocks: blocks,
        links: _linksAfterMove(plot, moved, blocks),
      ),
    );
    setState(() => _dragId = null);
  }

  void _onBlockTap(PlotBlock block) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlotBlockPage(store: widget.store, blockId: block.id),
      ),
    );
  }

  void _addBlock(BuildContext context) {
    final plot = _plotOf(widget.store);
    final n = plot.blocks.length;
    final block = PlotBlock(
      id: newId(),
      title: '',
      text: '',
      x: 120.0 + (n % 6) * 210,
      y: 120.0 + (n ~/ 6) * 150,
    );
    widget.store.savePlot(plot.copyWith(blocks: [...plot.blocks, block]));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlotBlockPage(store: widget.store, blockId: block.id),
      ),
    );
  }
}

/// Прилипание: блок встаёт вплотную к соседу, если зазор не больше [_snapPx].
Offset _snapped(String id, Offset pos, List<PlotBlock> blocks) {
  var x = pos.dx;
  var y = pos.dy;
  double? snapX;
  double? snapY;
  var bestX = _snapPx + 1;
  var bestY = _snapPx + 1;
  for (final o in blocks) {
    if (o.id == id) continue;
    final overlapY = y < o.y + _blockH && y + _blockH > o.y;
    final overlapX = x < o.x + _blockW && x + _blockW > o.x;
    if (overlapY) {
      for (final cand in [o.x - _blockW, o.x + _blockW]) {
        final d = (x - cand).abs();
        if (d <= _snapPx && d < bestX) {
          bestX = d;
          snapX = cand;
        }
      }
    }
    if (overlapX) {
      for (final cand in [o.y - _blockH, o.y + _blockH]) {
        final d = (y - cand).abs();
        if (d <= _snapPx && d < bestY) {
          bestY = d;
          snapY = cand;
        }
      }
    }
  }
  x = snapX ?? x;
  y = snapY ?? y;
  return Offset(_clampD(x, _canvasW - _blockW), _clampD(y, _canvasH - _blockH));
}

/// Касание краями без зазора (с допуском 0.5 px).
bool _touches(PlotBlock a, PlotBlock b) {
  final overlapY = a.y < b.y + _blockH && a.y + _blockH > b.y;
  final overlapX = a.x < b.x + _blockW && a.x + _blockW > b.x;
  final sideBySide =
      overlapY &&
      ((a.x - (b.x + _blockW)).abs() < 0.5 ||
          (a.x + _blockW - b.x).abs() < 0.5);
  final stacked =
      overlapX &&
      ((a.y - (b.y + _blockH)).abs() < 0.5 ||
          (a.y + _blockH - b.y).abs() < 0.5);
  return sideBySide || stacked;
}

/// Связи переходят к блоку по факту касания: пары, которые больше не
/// касаются, убираются; новые касания получают связь.
List<PlotLink> _linksAfterMove(
  PlotBoard plot,
  PlotBlock moved,
  List<PlotBlock> blocks,
) {
  final result = [
    for (final l in plot.links)
      if (l.fromId != moved.id && l.toId != moved.id) l,
  ];
  for (final o in blocks) {
    if (o.id == moved.id || !_touches(moved, o)) continue;
    final existing = [
      for (final l in plot.links)
        if ((l.fromId == moved.id && l.toId == o.id) ||
            (l.toId == moved.id && l.fromId == o.id))
          l,
    ];
    result.add(
      existing.isNotEmpty
          ? existing.first
          : PlotLink(id: newId(), fromId: moved.id, toId: o.id),
    );
  }
  return result;
}

class _BlockCard extends StatelessWidget {
  const _BlockCard({
    required this.number,
    required this.block,
    required this.onTap,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
  });

  final int number;
  final PlotBlock block;
  final VoidCallback onTap;
  final VoidCallback onPanStart;
  final void Function(Offset delta) onPanUpdate;
  final VoidCallback onPanEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      onPanStart: (_) => onPanStart(),
      onPanUpdate: (details) => onPanUpdate(details.delta),
      onPanEnd: (_) => onPanEnd(),
      child: Container(
        width: _blockW,
        height: _blockH,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: scheme.primary,
                  child: Text(
                    '$number',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    block.title.isEmpty ? '—' : block.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                block.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlotBlockPage extends StatefulWidget {
  const PlotBlockPage({super.key, required this.store, required this.blockId});

  final AppStore store;
  final String blockId;

  @override
  State<PlotBlockPage> createState() => _PlotBlockPageState();
}

class _PlotBlockPageState extends State<PlotBlockPage> {
  late final PlotBlock? _initial = _find();
  late final TextEditingController _title = TextEditingController(
    text: _initial?.title ?? '',
  );
  late final TextEditingController _text = TextEditingController(
    text: _initial?.text ?? '',
  );

  PlotBlock? _find() {
    for (final b in _plotOf(widget.store).blocks) {
      if (b.id == widget.blockId) return b;
    }
    return null;
  }

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final plot = _plotOf(widget.store);
    if (_find() == null) return;
    widget.store.savePlot(
      plot.copyWith(
        blocks: [
          for (final b in plot.blocks)
            b.id == widget.blockId
                ? b.copyWith(title: _title.text.trim(), text: _text.text)
                : b,
        ],
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final block = _find();
    if (block == null) return;
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить блок?', 'Delete block?'),
      message: block.title.isEmpty ? '—' : block.title,
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    final plot = _plotOf(widget.store);
    widget.store.savePlot(
      PlotBoard(
        blocks: [
          for (final b in plot.blocks)
            if (b.id != widget.blockId) b,
        ],
        links: [
          for (final l in plot.links)
            if (l.fromId != widget.blockId && l.toId != widget.blockId) l,
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Блок', 'Block')),
        actions: [
          IconButton(
            tooltip: tr(context, 'Удалить', 'Delete'),
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
          IconButton(
            tooltip: tr(context, 'Сохранить', 'Save'),
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(appGap),
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(
              labelText: tr(context, 'Название', 'Title'),
            ),
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _text,
            minLines: 5,
            maxLines: 15,
            decoration: InputDecoration(
              labelText: tr(context, 'Описание', 'Description'),
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}
