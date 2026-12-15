import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_core/mapskart_core.dart' hide SpeciesCheck, TreeStatus;
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/review/review_api.dart';
import 'package:mapskart_dashboard/features/review/review_format.dart';
import 'package:mapskart_dashboard/features/review/review_providers.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The tree's photos as tiles, each from a signed URL. A tile opens the
/// photo large.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({required this.photos, super.key});

  final List<TreePhoto> photos;

  static const _minTile = 180.0;
  static const double _gap = PulseSpace.s3;

  /// The order the phone takes them in.
  static const List<String> _order = [
    'fullTree',
    'trunk',
    'canopy',
    'tag',
    'leaf',
    'bark',
  ];

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return Text(
        context.l10n.photoNone,
        style: const TextStyle(color: PulseColors.inkMuted),
      );
    }
    int rank(TreePhoto p) {
      final i = _order.indexOf(p.kind);
      return i < 0 ? _order.length : i;
    }

    final sorted = [...photos]..sort((a, b) => rank(a).compareTo(rank(b)));
    return LayoutBuilder(
      builder: (context, box) {
        final cols = ((box.maxWidth + _gap) / (_minTile + _gap)).floor().clamp(
          1,
          6,
        );
        final width = (box.maxWidth - _gap * (cols - 1)) / cols;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final p in sorted)
              SizedBox(
                width: width,
                child: _PhotoTile(photo: p),
              ),
          ],
        );
      },
    );
  }
}

class _PhotoTile extends ConsumerWidget {
  const _PhotoTile({required this.photo});

  final TreePhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final label = photoLabel(l10n, photo.kind);
    final url = switch (ref.watch(photoUrlProvider(photo.path)).value) {
      Ok(:final value) => value,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          button: url != null,
          label: l10n.photoOpen(label),
          child: Material(
            color: const Color(0xFF16302A),
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: PulseColors.line),
              borderRadius: BorderRadius.circular(PulseRadius.md),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('photo-${photo.kind}'),
              onTap: url == null
                  ? null
                  : () => unawaited(_openLarge(context, url, label)),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: url == null
                    ? _Placeholder(text: l10n.photoUnavailable)
                    : Image.network(
                        url.toString(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _Placeholder(text: l10n.photoUnavailable),
                      ),
              ),
            ),
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Future<void> _openLarge(BuildContext context, Uri url, String label) =>
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: PulseColors.surfaceRaised,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PulseSpace.s5,
                  PulseSpace.s3,
                  PulseSpace.s2,
                  PulseSpace.s3,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.photoClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.network(
                    url.toString(),
                    fit: BoxFit.contain,
                    errorBuilder: (context, _, _) => SizedBox(
                      height: 200,
                      child: _Placeholder(text: context.l10n.photoUnavailable),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          const Icon(Icons.image_outlined, color: PulseColors.inkMuted),
          Text(
            text,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        ],
      ),
    );
  }
}
