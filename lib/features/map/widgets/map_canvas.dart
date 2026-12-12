import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/map/data/google_tile_session.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/data/tile_source.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';
import 'package:mapskart_capture/features/map/widgets/base_map_labels.dart';
import 'package:mapskart_capture/features/map/widgets/tree_pin_map.dart';
import 'package:mapskart_capture/features/map/widgets/tree_tile_map.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Draws the trees on the base map chosen in settings. Falls back to
/// OpenStreetMap when this build lacks the chosen provider's key, and to
/// the offline grid when a Google session can't be started.
class MapCanvas extends ConsumerWidget {
  const MapCanvas({
    required this.views,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final List<TreeView> views;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(mapKeysProvider);
    final chosen = ref.watch(settingsProvider.select((s) => s.baseMap));
    final map = keys.supports(chosen) ? chosen : BaseMap.osm;
    Widget grid() =>
        TreePinMap(views: views, selectedId: selectedId, onSelect: onSelect);
    Widget tiles(TileSource source) => TreeTileMap(
      source: source,
      views: views,
      selectedId: selectedId,
      onSelect: onSelect,
    );
    if (map.provider != MapProvider.google) {
      final source = tileSourceFor(map, keys);
      return source == null ? grid() : tiles(source);
    }
    final type = map == BaseMap.googleSatellite
        ? GoogleMapType.satellite
        : GoogleMapType.roadmap;
    return switch (ref.watch(googleTileSessionProvider(type))) {
      AsyncData(value: Ok(:final value)) => tiles(
        tileSourceFor(map, keys, googleSession: value)!,
      ),
      AsyncData(value: Err(:final failure)) => _WithNotice(
        notice: context.l10n.mapUnavailable(
          context.l10n.baseMapLabel(map),
          failure.code,
        ),
        child: grid(),
      ),
      AsyncError() => _WithNotice(
        notice: context.l10n.mapUnavailable(
          context.l10n.baseMapLabel(map),
          'error',
        ),
        child: grid(),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _WithNotice extends StatelessWidget {
  const _WithNotice({required this.notice, required this.child});
  final String notice;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: child),
        PositionedDirectional(
          top: 8,
          start: 12,
          end: 12,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PulseColors.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(PulseRadius.sm),
              border: Border.all(color: PulseColors.warning),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                notice,
                style: const TextStyle(
                  fontSize: 12,
                  color: PulseColors.warning,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
