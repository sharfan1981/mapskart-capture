import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// The 300 px viewfinder: last photo of [kind], framing marks, prompt and
/// shutter button.
class PhotoViewer extends StatelessWidget {
  const PhotoViewer({
    required this.kind,
    required this.photoKey,
    required this.allTaken,
    required this.busy,
    required this.onShoot,
    super.key,
  });

  final PhotoKind kind;
  final String? photoKey;
  final bool allTaken;
  final bool busy;
  final VoidCallback onShoot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kindLabel = l10n.photoKind(kind);
    return Container(
      height: 300,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.lg),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photoKey case final key?)
            StoredPhoto(photoKey: key, semanticLabel: kindLabel)
          else
            Center(
              child: Text(
                l10n.noPhotoYet,
                style: const TextStyle(color: PulseColors.inkMuted),
              ),
            ),
          const _FrameMarks(),
          PositionedDirectional(
            top: 16,
            start: 0,
            end: 0,
            child: Center(
              child: _Badge(
                text: allTaken
                    ? l10n.allPhotosTaken
                    : l10n.capturePrompt(kindLabel.toLowerCase()),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 16,
            start: 0,
            end: 0,
            child: Center(
              child: _Shutter(
                busy: busy,
                label: l10n.takePhotoOf(kindLabel.toLowerCase()),
                onPressed: onShoot,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo bytes from the photo store, by key.
class StoredPhoto extends ConsumerWidget {
  const StoredPhoto({
    required this.photoKey,
    required this.semanticLabel,
    super.key,
    this.fit = BoxFit.cover,
  });

  final String photoKey;
  final String semanticLabel;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(photoBytesProvider(photoKey)).value;
    if (bytes == null) return const ColoredBox(color: PulseColors.fieldGreen);
    return Image.memory(
      bytes,
      fit: fit,
      semanticLabel: semanticLabel,
      gaplessPlayback: true,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PulseColors.surface.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({
    required this.busy,
    required this.label,
    required this.onPressed,
  });

  final bool busy;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        shape: const CircleBorder(
          side: BorderSide(color: PulseColors.ink, width: 4),
        ),
        color: PulseColors.pulseGreen,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: busy ? null : onPressed,
          child: SizedBox.square(
            dimension: 64,
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: PulseColors.onGreen,
                    ),
                  )
                : const Icon(
                    Icons.photo_camera_outlined,
                    color: PulseColors.onGreen,
                  ),
          ),
        ),
      ),
    );
  }
}

class _FrameMarks extends StatelessWidget {
  const _FrameMarks();

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: PulseColors.pulseGreen, width: 3);
    Widget mark(Border border) => SizedBox.square(
      dimension: 28,
      child: DecoratedBox(decoration: BoxDecoration(border: border)),
    );
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                mark(const Border(left: side, top: side)),
                mark(const Border(right: side, top: side)),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                mark(const Border(left: side, bottom: side)),
                mark(const Border(right: side, bottom: side)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
