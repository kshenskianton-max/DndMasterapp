import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

const double _blockW = 180;
const double _blockH = 110;
const double _canvasW = 2400;
const double _canvasH = 1800;

PlotBoard _plotOf(AppStore store) =>
    store.activeCampaign?.plot ?? const PlotBoard();

double _clampD(double value, double max) {
  if (value < 0) return 0;
  return value > max ? max : value;
}

/// Сюжетная доска: блоки на холсте, стрелки между ними.
class PlotBoardPage extends StatefulWidget {
  const PlotBoardPage({super.key, required this.store});

  final AppStore store;

  @override
  State<PlotBoardPage> createState() => _PlotBoardPageState();
}

class _PlotBoardPageState extends State<PlotBoardPage> {
  final TransformationController _zoom = TransformationController();
  bool _linkMode = false;
  String? _linkFrom;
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
              message: tr(context, 'Сначала создайте кампанию', 'Create a campaign first'),
            ),
          );
        }
        final plot = campaign.plot;
        final positions = <String, Offset>{
          for (final b in plot.blocks) b.id: Offset(b.x, b.y),
        };
        if (_dragId != null) positions[_dragId!] = _dragPos;
        final scheme = Theme.of(context).colorScheme;
        final String hint;
        if (_linkMode) {
          hint = _linkFrom == null
              ? tr(
                  context,
                  'Связь: нажмите блок, из которого идёт стрелка',
                  'Link: tap the block the arrow starts from',
                )
              : tr(
                  context,
                  'Теперь нажмите блок, куда ведёт стрелка',
                  'Now tap the block the arrow points to',
                );
        } else {
          hint = tr(
            context,
            'Перетаскивайте блоки. Нажмите блок, чтобы открыть его.',
            'Drag blocks. Tap a block to open it.',
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Сюжетная доска', 'Plot board')),
            actions: [
              IconButton(
                tooltip: tr(context, 'Режим связей', 'Link mode'),
                icon: Icon(_linkMode ? Icons.link_off : Icons.link),
                onPressed: () => setState(() {
                  _linkMode = !_linkMode;
                  _linkFrom = null;
                }),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'Блок', 'Block')),
            onPressed: () => _addBlock(context),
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
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _LinksPainter(
                              links: plot.links,
                              positions: positions,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        for (final block in plot.blocks)
                          Positioned(
                            left: positions[block.id]!.dx,
                            top: positions[block.id]!.dy,
                            child: _BlockCard(
                              block: block,
                              selected: _linkFrom == block.id,
                              onTap: () => _onBlockTap(block),
                              onPanStart: () => _startDrag(block),
                              onPanUpdate: (delta) => _moveDrag(block, delta),
                              onPanEnd: () => _endDrag(block),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _startDrag(PlotBlock block) {
    if (_linkMode) return;
    setState(() {
      _dragId = block.id;
      _dragPos = Offset(block.x, block.y);
    });
  }

  void _moveDrag(PlotBlock block, Offset delta) {
    if (_dragId != block.id) return;
    final scale = _zoom.value.getMaxScaleOnAxis();
    setState(() {
      _dragPos = Offset(
        _clampD(_dragPos.dx + delta.dx / scale, _canvasW - _blockW),
        _clampD(_dragPos.dy + delta.dy / scale, _canvasH - _blockH),
      );
    });
  }

  void _endDrag(PlotBlock block) {
    if (_dragId != block.id) return;
    final plot = _plotOf(widget.store);
    widget.store.savePlot(
      plot.copyWith(
        blocks: [
          for (final b in plot.blocks)
            b.id == block.id
                ? b.copyWith(x: _dragPos.dx, y: _dragPos.dy)
                : b,
        ],
      ),
    );
    setState(() => _dragId = null);
  }

  void _onBlockTap(PlotBlock block) {
    if (!_linkMode) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PlotBlockPage(store: widget.store, blockId: block.id),
        ),
      );
      return;
    }
    final from = _linkFrom;
    if (from == null) {
      setState(() => _linkFrom = block.id);
      return;
    }
    setState(() => _linkFrom = null);
    if (from == block.id) return;
    final plot = _plotOf(widget.store);
    final exists = plot.links.any(
      (l) => l.fromId == from && l.toId == block.id,
    );
    // Повторный выбор той же пары удаляет стрелку.
    final links = exists
        ? [
            for (final l in plot.links)
              if (!(l.fromId == from && l.toId == block.id)) l,
          ]
        : [
            ...plot.links,
            PlotLink(id: newId(), fromId: from, toId: block.id),
          ];
    widget.store.savePlot(plot.copyWith(links: links));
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

class _BlockCard extends StatelessWidget {
  const _BlockCard({
    required this.block,
    required this.selected,
    required this.onTap,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
  });

  final PlotBlock block;
  final bool selected;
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
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              block.title.isEmpty ? '—' : block.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall,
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

/// Стрелки между блоками: от края одного блока к краю другого.
class _LinksPainter extends CustomPainter {
  _LinksPainter({
    required this.links,
    required this.positions,
    required this.color,
  });

  final List<PlotLink> links;
  final Map<String, Offset> positions;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    const center = Offset(_blockW / 2, _blockH / 2);
    for (final link in links) {
      final a = positions[link.fromId];
      final b = positions[link.toId];
      if (a == null || b == null) continue;
      final ca = a + center;
      final cb = b + center;
      final delta = cb - ca;
      final length = delta.distance;
      if (length == 0) continue;
      final unit = delta / length;
      final edge = _edgeDistance(unit);
      final start = ca + unit * edge;
      final end = cb - unit * edge;
      canvas.drawLine(start, end, line);
      final perp = Offset(-unit.dy, unit.dx);
      final base = end - unit * 12;
      final head = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(base.dx + perp.dx * 6, base.dy + perp.dy * 6)
        ..lineTo(base.dx - perp.dx * 6, base.dy - perp.dy * 6)
        ..close();
      canvas.drawPath(head, fill);
    }
  }

  double _edgeDistance(Offset unit) {
    const hw = _blockW / 2;
    const hh = _blockH / 2;
    final ux = unit.dx.abs();
    final uy = unit.dy.abs();
    final tx = ux < 1e-9 ? double.infinity : hw / ux;
    final ty = uy < 1e-9 ? double.infinity : hh / uy;
    return math.min(tx, ty) + 4;
  }

  @override
  bool shouldRepaint(covariant _LinksPainter oldDelegate) =>
      oldDelegate.links != links ||
      oldDelegate.positions != positions ||
      oldDelegate.color != color;
}

/// Редактирование блока сюжетной доски.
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
