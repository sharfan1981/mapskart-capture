import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/map/data/map_keys.dart';
import 'package:mapskart_capture/features/map/domain/base_map.dart';
import 'package:mapskart_capture/features/map/widgets/base_map_labels.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the base-map chooser; the choice is saved in settings.
Future<void> showBaseMapSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  backgroundColor: PulseColors.surfaceRaised,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => const BaseMapSheet(),
);

/// Lists every base map; ones this build has no key for are disabled.
class BaseMapSheet extends ConsumerWidget {
  const BaseMapSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final keys = ref.watch(mapKeysProvider);
    final current = ref.watch(settingsProvider.select((s) => s.baseMap));
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.chooseBaseMap,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            for (final map in BaseMap.values)
              _BaseMapTile(
                map: map,
                selected: map == current,
                enabled: keys.supports(map),
                detail: l10n.baseMapDetail(map, keys),
                onTap: () async {
                  await ref
                      .read(settingsProvider.notifier)
                      .update((s) => s.copyWith(baseMap: map));
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _BaseMapTile extends StatelessWidget {
  const _BaseMapTile({
    required this.map,
    required this.selected,
    required this.enabled,
    required this.detail,
    required this.onTap,
  });

  final BaseMap map;
  final bool selected;
  final bool enabled;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      selected: selected,
      selectedColor: PulseColors.pulseGreen,
      minTileHeight: 56,
      leading: Icon(_icon(map)),
      title: Text(context.l10n.baseMapLabel(map)),
      subtitle: Text(detail, style: const TextStyle(fontSize: 12)),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }

  static IconData _icon(BaseMap map) => switch (map) {
    BaseMap.mapboxSatellite || BaseMap.googleSatellite => Icons.satellite_alt,
    BaseMap.offlineGrid => Icons.grid_on,
    _ => Icons.map_outlined,
  };
}
