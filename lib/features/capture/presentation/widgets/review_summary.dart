import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_gallery.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/photo_viewer.dart';
import 'package:mapskart_capture/features/trees/domain/measurements.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Photo, species, location and the three key measurements.
class ReviewSummary extends ConsumerWidget {
  const ReviewSummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final r = ref.watch(captureProvider);
    if (r == null) return const SizedBox.shrink();
    final species = r.species;
    final subtitle = [
      ?species?.localName,
      if (r.gps case final g?) formatLatLng(g.latitude, g.longitude),
    ].join(' · ');
    String m(double? v) =>
        v == null ? l10n.dash : l10n.valueM(formatOneDecimal(v));
    final dbh = r.dbhCm;
    return PulseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              GestureDetector(
                onTap: r.photos.isEmpty
                    ? null
                    : () => showPhotoGallery(
                        context,
                        photos: orderedPhotos(r.photos),
                        initial: PhotoKind.fullTree,
                      ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.square(
                    dimension: 56,
                    child: switch (r.photos[PhotoKind.fullTree]) {
                      final key? => StoredPhoto(
                        photoKey: key,
                        semanticLabel: '',
                      ),
                      null => const ColoredBox(color: PulseColors.fieldGreen),
                    },
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      species == null
                          ? l10n.speciesNotSet
                          : '${species.scientificName}'
                                '${species.confirmed ? '' : '?'}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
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
            ],
          ),
          Row(
            children: [
              _Stat(label: l10n.heightLabel, value: m(r.heightM)),
              _Stat(label: l10n.canopyLabel, value: m(r.canopyM)),
              _Stat(
                label: l10n.dbhLabel,
                value: dbh == null
                    ? l10n.dash
                    : l10n.valueCm(formatOneDecimal(dbh)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
