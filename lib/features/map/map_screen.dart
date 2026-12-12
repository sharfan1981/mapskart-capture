import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/map/widgets/base_map_sheet.dart';
import 'package:mapskart_capture/features/map/widgets/map_canvas.dart';
import 'package:mapskart_capture/features/map/widgets/map_filters.dart';
import 'package:mapskart_capture/features/map/widgets/tree_sheet.dart';
import 'package:mapskart_capture/features/trees/domain/tree_status.dart';
import 'package:material_ui/material_ui.dart';

/// Trees on a plot map, filterable, with the selected tree's details.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  MapFilter _filter = MapFilter.all;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = ref
        .watch(treeViewsProvider)
        .where((v) => v.record.gps != null)
        .toList();
    final shown = all.where((v) => _filter.matches(v.status)).toList();
    final selected = shown.where((v) => v.record.id == _selectedId).firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  _Header(
                    title: l10n.treeMap,
                    subtitle:
                        ref.watch(
                          sessionProvider.select((s) => s?.projectName),
                        ) ??
                        '',
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: MapFilters(
                      selected: _filter,
                      counts: {
                        for (final f in MapFilter.values)
                          f: all.where((v) => f.matches(v.status)).length,
                      },
                      onSelected: (f) => setState(() => _filter = f),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: all.isEmpty
                  ? Center(
                      child: Text(
                        l10n.mapNoLocations,
                        style: const TextStyle(color: PulseColors.inkMuted),
                      ),
                    )
                  : MapCanvas(
                      views: shown,
                      selectedId: selected?.record.id,
                      onSelect: (id) => setState(() => _selectedId = id),
                    ),
            ),
            TreeSheet(view: selected),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 4,
      children: [
        IconButton(
          tooltip: context.l10n.back,
          onPressed: () => context.go(Routes.home),
          icon: const Icon(Icons.chevron_left, size: 28),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: PulseColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: context.l10n.chooseBaseMap,
          onPressed: () => showBaseMapSheet(context),
          icon: const Icon(Icons.layers_outlined),
        ),
      ],
    );
  }
}

/// Status filter for the map.
enum MapFilter {
  all,
  ready,
  fix;

  bool matches(TreeStatus s) => switch (this) {
    MapFilter.all => true,
    MapFilter.ready => s == TreeStatus.ready,
    MapFilter.fix => s != TreeStatus.ready,
  };
}
