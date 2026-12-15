import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The map's top-right button: the current basemap's short name; opens
/// [BasemapMenu].
class BasemapButton extends StatelessWidget {
  const BasemapButton({
    required this.baseMap,
    required this.open,
    required this.onPressed,
    super.key,
  });

  final BaseMap baseMap;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Tooltip(
      message: l10n.mapLayersButton,
      child: OutlinedButton.icon(
        key: const Key('basemapButton'),
        onPressed: onPressed,
        icon: const Icon(Icons.layers_outlined, size: 18),
        label: Text(
          baseMap == BaseMap.offlineGrid
              ? l10n.basemapGridShort
              : l10n.basemapOsmShort,
        ),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
          backgroundColor: open
              ? PulseColors.surfaceSelected
              : PulseColors.surfaceRaised,
          foregroundColor: PulseColors.ink,
          side: const BorderSide(color: PulseColors.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PulseRadius.md),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// One basemap row. `map` is null for the drone imagery, which has no
/// `BaseMap` yet.
typedef _Option = ({
  String id,
  BaseMap? map,
  String name,
  String? note,
  Color swatch,
});

/// The "Basemap and layers" panel. Basemaps the build has no key for
/// (Mapbox, Google) and the project drone imagery are listed greyed out:
/// the web bundle carries no map keys (ruling), they come in a later
/// update.
class BasemapMenu extends StatelessWidget {
  const BasemapMenu({
    required this.keys,
    required this.current,
    required this.layers,
    required this.onPick,
    required this.onZones,
    required this.onTags,
    super.key,
  });

  final MapKeys keys;
  final BaseMap current;
  final ({bool zones, bool tags}) layers;
  final ValueChanged<BaseMap> onPick;
  final ValueChanged<bool> onZones;
  final ValueChanged<bool> onTags;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = <_Option>[
      (
        id: BaseMap.osm.name,
        map: BaseMap.osm,
        name: l10n.basemapOsm,
        note: l10n.basemapOsmNote,
        swatch: const Color(0xFFE4E8DF),
      ),
      (
        id: BaseMap.mapboxStreets.name,
        map: BaseMap.mapboxStreets,
        name: l10n.basemapMapboxStreets,
        note: null,
        swatch: const Color(0xFF2A3431),
      ),
      (
        id: BaseMap.mapboxSatellite.name,
        map: BaseMap.mapboxSatellite,
        name: l10n.basemapMapboxSatellite,
        note: null,
        swatch: const Color(0xFF3B4A2E),
      ),
      (
        id: BaseMap.googleRoadmap.name,
        map: BaseMap.googleRoadmap,
        name: l10n.basemapGoogleRoadmap,
        note: null,
        swatch: const Color(0xFFF1F3F4),
      ),
      (
        id: BaseMap.googleSatellite.name,
        map: BaseMap.googleSatellite,
        name: l10n.basemapGoogleSatellite,
        note: null,
        swatch: const Color(0xFF33402A),
      ),
      (
        id: 'drone',
        map: null,
        name: l10n.basemapDrone,
        note: null,
        swatch: const Color(0xFF4A5A36),
      ),
      (
        id: BaseMap.offlineGrid.name,
        map: BaseMap.offlineGrid,
        name: l10n.basemapGrid,
        note: l10n.basemapGridNote,
        swatch: const Color(0xFF0A1714),
      ),
    ];
    const heading = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: PulseColors.inkMuted,
    );
    return Semantics(
      container: true,
      label: l10n.mapLayersButton,
      child: Material(
        color: PulseColors.surfaceRaised,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: PulseColors.line),
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 272,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(PulseSpace.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(l10n.basemapTitle, style: heading),
                ),
                for (final o in options) _tile(l10n, o),
                const Divider(color: PulseColors.line, height: PulseSpace.s4),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(l10n.mapShowOn, style: heading),
                ),
                CheckboxListTile(
                  key: const Key('layer-zones'),
                  value: layers.zones,
                  onChanged: (v) => onZones(v ?? false),
                  title: Text(
                    l10n.mapZoneOutlines,
                    style: const TextStyle(fontSize: 13),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                ),
                CheckboxListTile(
                  key: const Key('layer-tags'),
                  value: layers.tags,
                  onChanged: (v) => onTags(v ?? false),
                  title: Text(
                    l10n.mapTreeTags,
                    style: const TextStyle(fontSize: 13),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(AppLocalizations l10n, _Option o) {
    final map = o.map;
    final enabled = map != null && keys.supports(map);
    final selected = map == current;
    return ListTile(
      key: Key('basemap-${o.id}'),
      enabled: enabled,
      selected: selected,
      onTap: enabled ? () => onPick(map) : null,
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      selectedColor: PulseColors.pulseGreen,
      selectedTileColor: PulseColors.surfaceSelected,
      leading: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: o.swatch,
          borderRadius: BorderRadius.circular(PulseRadius.sm),
          border: Border.all(color: PulseColors.line),
        ),
      ),
      title: Text(
        o.name,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        enabled ? (o.note ?? '') : l10n.basemapNeedsKey,
        style: const TextStyle(fontSize: 11, color: PulseColors.inkMuted),
      ),
    );
  }
}
