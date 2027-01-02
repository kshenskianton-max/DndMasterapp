import 'package:material_ui/material_ui.dart';

import '../image_picker_util.dart';
import '../design/tokens.dart';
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

  /// null — глобальная карта; иначе id локации.
  String? _locationId;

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
        if (_locationId != null &&
            !campaign.locations.any((l) => l.id == _locationId)) {
          _locationId = null;
        }
        final map = widget.store.mapFor(campaign, _locationId);
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Карта', 'Map')),
            actions: [
              if (map.imageRef != null)
                IconButton(
                  tooltip: tr(context, 'Подгонять под сетку', 'Fit to grid'),
                  icon: Icon(
                    map.fitToGrid ? Icons.aspect_ratio : Icons.crop_free,
                  ),
                  onPressed: () => widget.store.setMapFit(
                    !map.fitToGrid,
                    locationId: _locationId,
                  ),
                ),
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
                  apply: (ref) =>
                      widget.store.setMapImage(ref, locationId: _locationId),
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
              _tabsRow(context, campaign),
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
      widget.store.updateMap(
        map.copyWith(partyX: cell.dx, partyY: cell.dy),
        locationId: _locationId,
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MarkerPage(
          store: widget.store,
          x: cell.dx,
          y: cell.dy,
          locationId: _locationId,
        ),
      ),
    );
  }

  void _editMarker(BuildContext context, MapMarker marker) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MarkerPage(
          store: widget.store,
          marker: marker,
          locationId: _locationId,
        ),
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
    widget.store.updateMap(
      map.copyWith(kmPerCell: value),
      locationId: _locationId,
    );
  }

  Widget _tabsRow(BuildContext context, Campaign campaign) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: appGap),
        children: [
          _mapTab(
            context,
            label: tr(context, 'Глобальная', 'Global'),
            selected: _locationId == null,
            onTap: () => setState(() => _locationId = null),
          ),
          for (final location in campaign.locations)
            _mapTab(
              context,
              label: location.name,
              selected: _locationId == location.id,
              onTap: () => setState(() => _locationId = location.id),
              onLongPress: () => _removeLocation(context, location.id),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => _addLocation(context),
              child: Text(tr(context, '+ Локация', '+ Location')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapTab(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: selected ? scheme.surfaceContainerHighest : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addLocation(BuildContext context) async {
    final name = await promptText(
      context,
      title: tr(context, 'Новая локация', 'New location'),
      label: tr(context, 'Например, Вайлдхейвен', 'For example, Wildhaven'),
    );
    if (name == null || name.trim().isEmpty) return;
    final id = widget.store.addLocation(name.trim());
    setState(() => _locationId = id);
  }

  Future<void> _removeLocation(BuildContext context, String id) async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'Удалить локацию?', 'Delete location?'),
      message: tr(
        context,
        'Карта и метки локации будут удалены',
        'Map and markers will be deleted',
      ),
      confirmLabel: tr(context, 'Удалить', 'Delete'),
    );
    if (!ok) return;
    widget.store.removeLocation(id);
    if (_locationId == id) setState(() => _locationId = null);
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
                child: ImageStore.view(
                  map.imageRef!,
                  fit: map.fitToGrid ? BoxFit.fill : BoxFit.contain,
                ),
              ),
            Positioned.fill(
              child: CustomPaint(painter: _GridPainter(scheme.outlineVariant)),
            ),
            for (final marker in map.markers)
              Positioned(
                left: marker.x * cellPx - 70,
                top: marker.y * cellPx - marker.size / 2 - 24,
                width: 140,
                child: IgnorePointer(
                  child: Center(
                    child: _MarkerLabel(text: marker.name.toLowerCase()),
                  ),
                ),
              ),
            for (final marker in map.markers)
              Positioned(
                left: marker.x * cellPx - marker.size / 2,
                top: marker.y * cellPx - marker.size / 2,
                child: GestureDetector(
                  key: ValueKey(marker.id),
                  onTap: () => onMarkerTap(marker),
                  child: Container(
                    width: marker.size,
                    height: marker.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.surfaceContainerHighest,
                      border: Border.all(
                        color: scheme.outlineVariant,
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.place,
                      size: marker.size * 0.6,
                      color: EsColors.labelPalette[marker.color.clamp(0, 5)],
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
                  backgroundColor: EsColors.labelPalette[4],
                  child: Icon(Icons.groups, size: 18, color: scheme.surface),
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
    this.locationId,
  });

  final AppStore store;
  final MapMarker? marker;
  final double x;
  final double y;

  /// Вкладка карты: null — глобальная, иначе локация.
  final String? locationId;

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
  late double _size = widget.marker?.size ?? 24;
  late int _color = widget.marker?.color ?? 0;
  late String _noteId = widget.marker?.noteId ?? '';

  String _linkedTitle(BuildContext context) {
    final notes = widget.store.activeCampaign?.notes ?? const <Note>[];
    for (final note in notes) {
      if (note.id == _noteId) return note.title;
    }
    return tr(context, 'Не связано', 'Not linked');
  }

  Future<void> _pickNote() async {
    final notes = widget.store.activeCampaign?.notes ?? const <Note>[];
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr(ctx, 'Связать с заметкой', 'Link to note')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: Text(tr(ctx, 'Не связано', 'Not linked')),
          ),
          for (final note in notes)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(note.id),
              child: Text(note.title),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _noteId = picked);
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _distance.dispose();
    super.dispose();
  }

  CampaignMap? get _map {
    final campaign = widget.store.activeCampaign;
    return campaign == null
        ? null
        : widget.store.mapFor(campaign, widget.locationId);
  }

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
      noteId: _noteId,
      distanceKm: distanceText.isEmpty ? null : double.tryParse(distanceText),
      size: _size,
      color: _color,
    );
    final markers = old == null
        ? [...map.markers, marker]
        : [for (final m in map.markers) m.id == old.id ? marker : m];
    widget.store.updateMap(
      map.copyWith(markers: markers),
      locationId: widget.locationId,
    );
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
      locationId: widget.locationId,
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
          const SizedBox(height: appGap),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'Связано', 'Linked')),
            subtitle: Text(_linkedTitle(context)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickNote,
          ),
          Row(
            children: [
              Text(
                tr(context, 'Размер', 'Size'),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '${_size.round()} px',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          Slider(
            min: 14,
            max: 36,
            value: _size,
            onChanged: (v) => setState(() => _size = v),
          ),
          Row(
            children: [
              Text(
                tr(context, 'мелкая', 'small'),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                tr(context, 'крупная', 'large'),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: appGap),
          Text(
            tr(context, 'Цвет', 'Color'),
            style: Theme.of(context).textTheme.labelSmall,
          ),
          Row(
            children: [
              for (var i = 0; i < EsColors.labelPalette.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: EsColors.labelPalette[i],
                          border: _color == i
                              ? Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  width: 2,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
