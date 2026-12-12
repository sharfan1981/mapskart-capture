import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/gps_card.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_tiles.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_viewer.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Step 1: the required photos and a GPS fix.
class PhotoGpsScreen extends ConsumerStatefulWidget {
  const PhotoGpsScreen({super.key});

  @override
  ConsumerState<PhotoGpsScreen> createState() => _PhotoGpsScreenState();
}

class _PhotoGpsScreenState extends ConsumerState<PhotoGpsScreen> {
  PhotoKind? _selected;
  bool _shooting = false;

  PhotoKind _firstMissing(Map<PhotoKind, String> photos) =>
      PhotoKind.values.firstWhere(
        (k) => k.isRequired && !photos.containsKey(k),
        orElse: () => PhotoKind.fullTree,
      );

  Future<void> _shoot(PhotoKind kind) async {
    setState(() => _shooting = true);
    final failure = await ref.read(captureProvider.notifier).takePhoto(kind);
    if (!mounted) return;
    setState(() {
      _shooting = false;
      _selected = null; // follow the next missing photo
    });
    if (failure != null) showMessage(context, context.l10n.cameraFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final photos = ref.watch(captureProvider.select((r) => r?.photos)) ?? {};
    final selected = _selected ?? _firstMissing(photos);
    final allTaken = PhotoKind.values.every(
      (k) => !k.isRequired || photos.containsKey(k),
    );
    return CaptureScaffold(
      step: 1,
      stepName: l10n.stepPhoto,
      backRoute: Routes.home,
      nextLabel: l10n.nextMeasurements,
      nextRoute: Routes.captureMeasure,
      children: [
        PhotoViewer(
          kind: selected,
          photoKey: photos[selected],
          allTaken: allTaken && _selected == null,
          busy: _shooting,
          onShoot: () => _shoot(selected),
        ),
        PhotoTiles(
          photos: photos,
          selected: selected,
          onSelect: (k) => setState(() => _selected = k),
        ),
        const GpsCard(),
      ],
    );
  }
}
