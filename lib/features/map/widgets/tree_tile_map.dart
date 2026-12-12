import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/map/data/tile_source.dart';
import 'package:mapskart_capture/features/map/widgets/map_pins.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Pins over real map tiles (OpenStreetMap, Mapbox or Google), fitted to
/// the trees on open. Pan and pinch to zoom.
class TreeTileMap extends StatelessWidget {
  const TreeTileMap({
    required this.source,
    required this.views,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final TileSource source;
  final List<TreeView> views;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// Android/iOS package id; OpenStreetMap's tile policy asks for it.
  static const userAgentPackageName = 'com.mapskart.mapskart_capture';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final points = [
      for (final v in views)
        LatLng(v.record.gps!.latitude, v.record.gps!.longitude),
    ];
    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            backgroundColor: PulseColors.surfaceRaised,
            maxZoom: source.maxZoom,
            initialCameraFit: points.isEmpty
                ? null
                : CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.all(56),
                    maxZoom: 18,
                  ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: source.urlTemplate,
              userAgentPackageName: userAgentPackageName,
              maxNativeZoom: source.maxZoom.round(),
              maxZoom: source.maxZoom,
            ),
            MarkerLayer(
              markers: [
                for (final (i, v) in views.indexed)
                  Marker(
                    key: ValueKey(v.record.id),
                    point: points[i],
                    width: kMinTouchTarget,
                    height: kMinTouchTarget,
                    child: TreePin(
                      color: statusColor(v.status),
                      selected: v.record.id == selectedId,
                      label: l10n.treePinLabel(
                        v.record.tag,
                        l10n.statusLabel(v.status),
                      ),
                      onTap: () => onSelect(v.record.id),
                    ),
                  ),
              ],
            ),
          ],
        ),
        PositionedDirectional(
          start: 12,
          bottom: 12,
          child: MapLegend(l10n: l10n),
        ),
        PositionedDirectional(
          end: 0,
          bottom: 0,
          child: _Attribution(text: source.attribution),
        ),
      ],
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
