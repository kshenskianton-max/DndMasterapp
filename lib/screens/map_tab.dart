import 'package:material_ui/material_ui.dart';

import '../image_picker_util.dart';
import '../image_store.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Размер поля карты в клетках и размер клетки в логических пикселях.
const int mapColumns = 40;
const int mapRows = 30;
const double cellPx = 36;

/// Вкладка «Карта»: сетка, метки и фишка группы. Масштабируется и
/// перемещается жестами.
class MapTab extends StatefulWidget {
  const MapTab({super.key, required this.store});

  final AppStore store;

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  bool _moveParty = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final campaign = widget.store.activeCampaign;
        if (campaign == null) {
          return Scaffold(
            appBar: AppBar(title: Text(tr(context, 'Карта', 'Map'))),
            body: EmptyState(
              icon: Icons.map_outlined,
              message: tr(
                context,
                'Сначала создайте кампанию',
                'Create a campaign first',
              ),
            ),
          );
        }
        final map = campaign.map;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Карта', 'Map')),
            actions: [
              IconButton(
                tooltip: tr(context, 'Список меток', 'Marker list'),
                icon: const Icon(Icons.format_list_bulleted),
                onPressed: () => _showList(context, map),
              ),
              IconButton(
                tooltip: tr(context, 'Картинка карты', 'Map image'),
                icon: const Icon(Icons.image_outlined),
                onPressed: () => editImage(
                  context,
                  current: map.imageRef,
                  apply: widget.store.setMapImage,
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Масштаб', 'Scale'),
                icon: const Icon(Icons.straighten_outlined),
                onPressed: () => _editScale(context, map),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: Icon(_moveParty ? Icons.place_outlined : Icons.groups),
            label: Text(
              _moveParty
                  ? tr(context, 'Режим меток', 'Marker mode')
                  : tr(context, 'Переместить группу', 'Move party'),
            ),
            onPressed: () => setState(() => _moveParty = !_moveParty),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(appGap),
                child: HintText(
                  _moveParty
                      ? tr(
                          context,
                          'Нажмите на клетку, чтобы переместить группу',
                          'Tap a cell to move the party',
                        )
                      : tr(
                          context,
                          'Нажмите на клетку, чтобы добавить метку. '
                              'Нажмите на метку, чтобы изменить.',
                          'Tap a cell to add a marker. Tap a marker to edit.',
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(appGap, 0, appGap, appGap),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _ScaleBadge(
                    text: tr(
                      context,
                      'Масштаб: 1 клетка = ${_fmt(map.kmPerCell)} км',
                      'Scale: 1 cell = ${_fmt(map.kmPerCell)} km',
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  constrained: false,
                  minScale: 0.5,
                  maxScale: 4,
                  boundaryMargin: const EdgeInsets.all(120),
                  child: _MapCanvas(
                    map: map,
                    onTap: (cell) => _onCellTap(context, map, cell),
                    onMarkerTap: (marker) => _editMarker(context, marker),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _onCellTap(BuildContext context, CampaignMap map, Offset cell) {
    if (_moveParty) {
      widget.store.updateMap(map.copyWith(partyX: cell.dx, partyY: cell.dy));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MarkerPage(store: widget.store, x: cell.dx, y: cell.dy),
      ),
    );
  }

  void _editMarker(BuildContext context, MapMarker marker) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MarkerPage(store: widget.store, marker: marker),
      ),
    );
  }

  Future<void> _editScale(BuildContext context, CampaignMap map) async {
    final text = await promptText(
      context,
      title: tr(context, 'Километров в клетке', 'Km per cell'),
      label: tr(context, 'км', 'km'),
      initial: _fmt(map.kmPerCell),
    );
    final value = double.tryParse((text ?? '').replaceAll(',', '.'));
    if (value == null || value <= 0) return;
    widget.store.updateMap(map.copyWith(kmPerCell: value));
  }

  void _showList(BuildContext context, CampaignMap map) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        if (map.markers.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(tr(sheetContext, 'Меток пока нет', 'No markers yet')),
            ),
          );
        }
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(appGap),
          children: [
            for (final marker in map.markers)
              ListTile(
                leading: Icon(markerIcon(marker.kind)),
                title: Text(marker.name),
                subtitle: Text(
                  marker.distanceKm == null
                      ? markerKindLabel(sheetContext, marker.kind)
                      : '${markerKindLabel(sheetContext, marker.kind)} · '
                            '${_fmt(marker.distanceKm!)} км',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _editMarker(context, marker);
                },
              ),
          ],
        );
      },
    );
  }
}

String _fmt(double value) {
  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}

IconData markerIcon(MarkerKind kind) {
  return switch (kind) {
    MarkerKind.city => Icons.location_city,
    MarkerKind.village => Icons.home_outlined,
    MarkerKind.dungeon => Icons.warning_amber_outlined,
    MarkerKind.camp => Icons.local_fire_department_outlined,
    MarkerKind.landmark => Icons.flag_outlined,
    MarkerKind.other => Icons.place_outlined,
  };
}

String markerKindLabel(BuildContext context, MarkerKind kind) {
  return switch (kind) {
    MarkerKind.city => tr(context, 'Город', 'City'),
    MarkerKind.village => tr(context, 'Поселение', 'Village'),
    MarkerKind.dungeon => tr(context, 'Подземелье', 'Dungeon'),
    MarkerKind.camp => tr(context, 'Лагерь', 'Camp'),
    MarkerKind.landmark => tr(context, 'Ориентир', 'Landmark'),
    MarkerKind.other => tr(context, 'Другое', 'Other'),
  };
}

/// Поле карты: сетка, метки и фишка группы.
class _MapCanvas extends StatelessWidget {
  const _MapCanvas({
    required this.map,
    required this.onTap,
    required this.onMarkerTap,
  });

  final CampaignMap map;
  final void Function(Offset cell) onTap;
  final void Function(MapMarker marker) onMarkerTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = mapColumns * cellPx;
    final height = mapRows * cellPx;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final dx = (details.localPosition.dx / cellPx)
            .floorToDouble()
            .clamp(0, mapColumns - 1)
            .toDouble();
        final dy = (details.localPosition.dy / cellPx)
            .floorToDouble()
            .clamp(0, mapRows - 1)
            .toDouble();
        onTap(Offset(dx + 0.5, dy + 0.5));
      },
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            if (map.imageRef != null)
              Positioned.fill(
                child: ImageStore.view(map.imageRef!, fit: BoxFit.fill),
              ),
            Positioned.fill(
              child: CustomPaint(painter: _GridPainter(scheme.outlineVariant)),
            ),
            for (final marker in map.markers)
              Positioned(
                left: marker.x * cellPx - 70,
                top: marker.y * cellPx - 42,
                width: 140,
                child: IgnorePointer(
                  child: Center(child: _MarkerLabel(text: marker.name)),
                ),
              ),
            for (final marker in map.markers)
              Positioned(
                left: marker.x * cellPx - 14,
                top: marker.y * cellPx - 14,
                child: GestureDetector(
                  key: ValueKey(marker.id),
                  onTap: () => onMarkerTap(marker),
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: scheme.secondaryContainer,
                    child: Icon(
                      markerIcon(marker.kind),
                      size: 16,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: map.partyX * cellPx - 16,
              top: map.partyY * cellPx - 16,
              child: IgnorePointer(
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: scheme.primary,
                  child: Icon(Icons.groups, size: 18, color: scheme.onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkerLabel extends StatelessWidget {
  const _MarkerLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

class _ScaleBadge extends StatelessWidget {
  const _ScaleBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(text, style: Theme.of(context).textTheme.labelMedium),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += cellPx) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += cellPx) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.color != color;
}

/// Создание и редактирование метки. Расстояние задаётся вручную.
class MarkerPage extends StatefulWidget {
  const MarkerPage({
    super.key,
    required this.store,
    this.marker,
    this.x = 0,
    this.y = 0,
  });

  final AppStore store;
  final MapMarker? marker;
  final double x;
  final double y;

  @override
  State<MarkerPage> createState() => _MarkerPageState();
}

class _MarkerPageState extends State<MarkerPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.marker?.name ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.marker?.note ?? '',
  );
  late final TextEditingController _distance = TextEditingController(
    text: widget.marker?.distanceKm == null
        ? ''
        : _fmt(widget.marker!.distanceKm!),
  );
  late MarkerKind _kind = widget.marker?.kind ?? MarkerKind.other;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _distance.dispose();
    super.dispose();
  }

  CampaignMap? get _map => widget.store.activeCampaign?.map;

  void _save() {
    final map = _map;
    final name = _name.text.trim();
    if (map == null || name.isEmpty) return;
    final distanceText = _distance.text.trim().replaceAll(',', '.');
    final old = widget.marker;
    final marker = MapMarker(
      id: old?.id ?? newId(),
      name: name,
      kind: _kind,
      x: old?.x ?? widget.x,
      y: old?.y ?? widget.y,
      note: _note.text.trim(),
      distanceKm: distanceText.isEmpty ? null : double.tryParse(distanceText),
    );
    final markers = old == null
        ? [...map.markers, marker]
        : [for (final m in map.markers) m.id == old.id ? marker : m];
    widget.store.updateMap(map.copyWith(markers: markers));
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final map = _map;
    final old = widget.marker;
    if (map == null || old == null) return;
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить метку?', 'Delete marker?'),
      message: old.name,
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    widget.store.updateMap(
      map.copyWith(
        markers: [
          for (final m in map.markers)
            if (m.id != old.id) m,
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.marker == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew
              ? tr(context, 'Новая метка', 'New marker')
              : tr(context, 'Метка', 'Marker'),
        ),
        actions: [
          if (!isNew)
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
            controller: _name,
            autofocus: isNew,
            decoration: InputDecoration(
              labelText: tr(context, 'Название', 'Name'),
            ),
          ),
          const SizedBox(height: appGap),
          DropdownButtonFormField<MarkerKind>(
            initialValue: _kind,
            decoration: InputDecoration(
              labelText: tr(context, 'Тип места', 'Place type'),
            ),
            items: [
              for (final kind in MarkerKind.values)
                DropdownMenuItem<MarkerKind>(
                  value: kind,
                  child: Text(markerKindLabel(context, kind)),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _kind = value);
            },
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _distance,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr(
                context,
                'Расстояние от группы, км (вручную)',
                'Distance from party, km (manual)',
              ),
            ),
          ),
          const SizedBox(height: appGap),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: tr(context, 'Заметка', 'Note'),
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}
