import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_gallery.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_viewer.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// The record's photos as tappable thumbnails; a tap opens them full
/// screen. Hidden when no photo has been taken.
class ReviewPhotos extends StatelessWidget {
  const ReviewPhotos({required this.photos, super.key});

  final Map<PhotoKind, String> photos;

  static const _thumb = 72.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shots = orderedPhotos(photos);
    if (shots.isEmpty) return const SizedBox.shrink();
    return PulseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            l10n.photosTitle,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 10,
              children: [
                for (final (kind, key) in shots)
                  _Thumb(
                    photoKey: key,
                    label: l10n.photoKind(kind),
                    size: _thumb,
                    onTap: () =>
                        showPhotoGallery(context, photos: shots, initial: kind),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.photoKey,
    required this.label,
    required this.size,
    required this.onTap,
  });

  final String photoKey;
  final String label;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.viewPhoto(label),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          spacing: 4,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(PulseRadius.sm),
              child: SizedBox.square(
                dimension: size,
                child: StoredPhoto(photoKey: photoKey, semanticLabel: label),
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: PulseColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
