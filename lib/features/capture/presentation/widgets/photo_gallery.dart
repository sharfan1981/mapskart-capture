import 'package:flutter/gestures.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_viewer.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// A record's photos in capture order: full tree, trunk, canopy, tag.
List<(PhotoKind, String)> orderedPhotos(Map<PhotoKind, String> photos) => [
  for (final kind in PhotoKind.values)
    if (photos[kind] case final key?) (kind, key),
];

/// Opens the full-screen viewer on [initial]; swipe for the other photos.
Future<void> showPhotoGallery(
  BuildContext context, {
  required List<(PhotoKind, String)> photos,
  PhotoKind? initial,
}) {
  final start = photos.indexWhere((p) => p.$1 == initial);
  // A message bar would sit over the viewer's controls.
  ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) =>
          PhotoGalleryPage(photos: photos, initialIndex: start < 0 ? 0 : start),
    ),
  );
}

/// Full-screen photos: swipe between them, pinch or double-tap to zoom.
class PhotoGalleryPage extends StatefulWidget {
  const PhotoGalleryPage({
    required this.photos,
    this.initialIndex = 0,
    super.key,
  });

  final List<(PhotoKind, String)> photos;
  final int initialIndex;

  @override
  State<PhotoGalleryPage> createState() => _PhotoGalleryPageState();
}

class _PhotoGalleryPageState extends State<PhotoGalleryPage> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _turn(int by) => _pages.animateToPage(
    _index + by,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (kind, _) = widget.photos[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              title: l10n.photoPosition(
                l10n.photoKind(kind),
                _index + 1,
                widget.photos.length,
              ),
            ),
            Expanded(
              // Allow mouse and trackpad drags too, not only touch (web).
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context)
                    .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                child: PageView.builder(
                  controller: _pages,
                  // Panning a zoomed photo must not turn the page.
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  itemCount: widget.photos.length,
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _zoomed = false;
                  }),
                  itemBuilder: (_, i) => ZoomablePhoto(
                    key: ValueKey(widget.photos[i].$2),
                    photoKey: widget.photos[i].$2,
                    semanticLabel: l10n.photoKind(widget.photos[i].$1),
                    onZoomChanged: (z) {
                      if (z != _zoomed) setState(() => _zoomed = z);
                    },
                  ),
                ),
              ),
            ),
            _BottomBar(
              hint: l10n.zoomHint,
              onPrevious: _index > 0 ? () => _turn(-1) : null,
              onNext: _index < widget.photos.length - 1 ? () => _turn(1) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.hint,
    required this.onPrevious,
    required this.onNext,
  });

  final String hint;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.previousPhoto,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              hint,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
            ),
          ),
          IconButton(
            tooltip: l10n.nextPhoto,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 20, 8),
      child: Row(
        spacing: 8,
        children: [
          IconButton(
            tooltip: context.l10n.closePhoto,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One photo, fitted to the screen. Pinch to zoom up to 6×; double-tap
/// zooms 2.5× on that spot, or back out.
class ZoomablePhoto extends StatefulWidget {
  const ZoomablePhoto({
    required this.photoKey,
    required this.semanticLabel,
    required this.onZoomChanged,
    super.key,
  });

  final String photoKey;
  final String semanticLabel;
  final ValueChanged<bool> onZoomChanged;

  static const maxScale = 6.0;
  static const doubleTapScale = 2.5;

  @override
  State<ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<ZoomablePhoto> {
  final _transform = TransformationController();
  Offset _tapAt = Offset.zero;

  bool get _isZoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_isZoomed) {
      _transform.value = Matrix4.identity();
    } else {
      const s = ZoomablePhoto.doubleTapScale;
      // Scale about the tapped point.
      _transform.value = Matrix4.identity()
        ..translateByDouble(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
    }
    widget.onZoomChanged(_isZoomed);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _tapAt = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        maxScale: ZoomablePhoto.maxScale,
        onInteractionEnd: (_) => widget.onZoomChanged(_isZoomed),
        child: SizedBox.expand(
          child: StoredPhoto(
            photoKey: widget.photoKey,
            semanticLabel: widget.semanticLabel,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
