import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/trees/basemap_menu.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The dashboard's map keys: always empty (ruling: no Mapbox or Google key
/// in the web bundle), whatever defines the build was given. So only
/// OpenStreetMap and the plain grid can be drawn.
// Explicit on purpose: the defaults read MAPBOX/GOOGLE dart-defines.
// ignore: avoid_redundant_argument_values
const dashboardMapKeys = MapKeys(mapboxAccessToken: '', googleMapsApiKey: '');

/// The basemap picked in the map's menu.
final baseMapProvider = NotifierProvider<BaseMapController, BaseMap>(
  BaseMapController.new,
);

class BaseMapController extends Notifier<BaseMap> {
  BaseMapController({this.initial = BaseMap.osm});

  final BaseMap initial;

  @override
  BaseMap build() => initial;

  /// Ignored for a basemap this build can't draw.
  void pick(BaseMap map) {
    if (dashboardMapKeys.supports(map)) state = map;
  }
}

/// The "Show on map" toggles.
typedef MapLayers = ({bool zones, bool tags});

final mapLayersProvider = NotifierProvider<MapLayersController, MapLayers>(
  MapLayersController.new,
);

class MapLayersController extends Notifier<MapLayers> {
  @override
  MapLayers build() => (zones: true, tags: false);

  void setZones({required bool on}) => state = (zones: on, tags: state.tags);

  void setTags({required bool on}) => state = (zones: state.zones, tags: on);
}

/// Trees as status-coloured pins over a basemap, with zone outlines.
///
/// Draws at most [TreesApi.mapPinCap] pins; with more [points] it says so,
/// using [total] as the full count. [compact] (the Overview preview) draws
/// the plain grid with no menu, note or [footer].
class TreeMap extends ConsumerStatefulWidget {
  const TreeMap({
    required this.points,
    this.zones = const [],
    this.selectedId,
    this.onSelect,
    this.total,
    this.footer,
    this.compact = false,
    super.key,
  });

  final List<TreePoint> points;
  final List<ZoneShape> zones;
  final String? selectedId;
  final ValueChanged<String>? onSelect;
  final int? total;
  final Widget? footer;
  final bool compact;

  @override
  ConsumerState<TreeMap> createState() => _TreeMapState();
}

class _TreeMapState extends ConsumerState<TreeMap> {
  bool _menuOpen = false;

  /// Where the camera starts with nothing to fit: Peninsular Malaysia.
  static const _home = LatLng(4.2, 102);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact = widget.compact;
    final baseMap = compact ? BaseMap.offlineGrid : ref.watch(baseMapProvider);
    final layers = compact
        ? (zones: true, tags: false)
        : ref.watch(mapLayersProvider);
    final source = tileSourceFor(baseMap, dashboardMapKeys);
    final shown = widget.points.length > TreesApi.mapPinCap
        ? widget.points.sublist(0, TreesApi.mapPinCap)
        : widget.points;
    final coords = [for (final p in shown) LatLng(p.lat, p.lng)];
    final fitTo = coords.isNotEmpty
        ? coords
        : [for (final z in widget.zones) ...z.outline];

    final map = FlutterMap(
      // A new set of points refits the camera.
      key: ValueKey(Object.hashAll([for (final p in shown) p.id])),
      options: MapOptions(
        backgroundColor: source == null
            ? Colors.transparent
            : PulseColors.surfaceRaised,
        initialCenter: _home,
        initialZoom: 6,
        maxZoom: source?.maxZoom ?? 20,
        initialCameraFit: fitTo.isEmpty
            ? null
            : CameraFit.coordinates(
                coordinates: fitTo,
                padding: const EdgeInsets.all(56),
                maxZoom: 18,
              ),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        if (source != null)
          TileLayer(
            urlTemplate: source.urlTemplate,
            userAgentPackageName: 'com.mapskart.mapskart_dashboard',
            maxNativeZoom: source.maxZoom.round(),
            maxZoom: source.maxZoom,
          ),
        if (layers.zones)
          PolygonLayer(
            polygons: [
              for (final z in widget.zones)
                if (z.outline.length >= 3) _zonePolygon(z),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final (i, p) in shown.indexed)
              Marker(
                key: ValueKey(p.id),
                point: coords[i],
                width: kMinTouchTarget,
                height: kMinTouchTarget,
                child: _Pin(
                  color: p.status.color,
                  selected: p.id == widget.selectedId,
                  label: l10n.treePinLabel(p.tag, p.status.label(l10n)),
                  tag: layers.tags ? p.tag : null,
                  onTap: widget.onSelect == null
                      ? null
                      : () => widget.onSelect!(p.id),
                ),
              ),
          ],
        ),
      ],
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? PulseRadius.md : 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: source == null ? const Color(0xFF0A1714) : null,
          border: Border.all(color: PulseColors.line),
          borderRadius: BorderRadius.circular(compact ? PulseRadius.md : 16),
        ),
        child: Stack(
          children: [
            if (source == null)
              const Positioned.fill(
                child: CustomPaint(painter: _GridPainter()),
              ),
            Positioned.fill(child: map),
            if (source != null)
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: _Attribution(text: source.attribution),
              ),
            if (!compact) ...[
              if (widget.points.length > TreesApi.mapPinCap)
                PositionedDirectional(
                  start: PulseSpace.s3,
                  top: PulseSpace.s3,
                  end: 180,
                  child: _Note(
                    text: l10n.mapCapNote(
                      TreesApi.mapPinCap,
                      widget.total ?? widget.points.length,
                    ),
                  ),
                ),
              PositionedDirectional(
                end: PulseSpace.s3,
                top: PulseSpace.s3,
                child: BasemapButton(
                  baseMap: baseMap,
                  open: _menuOpen,
                  onPressed: () => setState(() => _menuOpen = !_menuOpen),
                ),
              ),
              if (_menuOpen)
                PositionedDirectional(
                  end: PulseSpace.s3,
                  top: 64,
                  bottom: PulseSpace.s3,
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: BasemapMenu(
                      keys: dashboardMapKeys,
                      current: baseMap,
                      layers: layers,
                      onPick: (m) => ref.read(baseMapProvider.notifier).pick(m),
                      onZones: (on) =>
                          ref.read(mapLayersProvider.notifier).setZones(on: on),
                      onTags: (on) =>
                          ref.read(mapLayersProvider.notifier).setTags(on: on),
                    ),
                  ),
                ),
              if (widget.footer case final footer?)
                PositionedDirectional(
                  start: PulseSpace.s3,
                  end: PulseSpace.s3,
                  bottom: source == null ? PulseSpace.s3 : 24,
                  child: footer,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Polygon _zonePolygon(ZoneShape z) {
    final colour = _parseColour(z.colour) ?? PulseColors.pulseGreen;
    return Polygon(
      points: z.outline,
      color: colour.withValues(alpha: 0.08),
      borderColor: colour,
      borderStrokeWidth: 2,
      pattern: StrokePattern.dashed(segments: const [8, 6]),
      label: z.name,
      labelStyle: TextStyle(
        color: colour,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        fontFamily: kPulseFontFamily,
      ),
    );
  }

  static Color? _parseColour(String? hex) {
    if (hex == null) return null;
    final s = hex.startsWith('#') ? hex.substring(1) : hex;
    if (s.length != 6) return null;
    final v = int.tryParse(s, radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }
}

/// A status-coloured dot with a 44 px hit area and, optionally, its tag
/// drawn below.
class _Pin extends StatelessWidget {
  const _Pin({
    required this.color,
    required this.selected,
    required this.label,
    required this.tag,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final String label;
  final String? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dot = selected ? 24.0 : 16.0;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Semantics(
          button: onTap != null,
          selected: selected,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox.square(
              dimension: kMinTouchTarget,
              child: Center(
                child: Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? PulseColors.ink : PulseColors.surface,
                      width: selected ? 3 : 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (tag case final t?)
          Positioned(
            top: kMinTouchTarget - 8,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Text(
                  t,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PulseColors.ink,
                    shadows: [
                      Shadow(color: PulseColors.surface, blurRadius: 2),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: PulseColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(PulseRadius.sm),
          border: Border.all(color: PulseColors.warning),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: PulseColors.warning),
          ),
        ),
      ),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PulseColors.surface.withValues(alpha: 0.8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(text, style: const TextStyle(fontSize: 10)),
      ),
    );
  }
}

/// The plain-grid basemap: 40 px squares, as on the canvas.
class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PulseColors.line
      ..strokeWidth = 1;
    const step = 40.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}
