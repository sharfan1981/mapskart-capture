import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/core/widgets/show_message.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/presentation/tree_labels.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the photo measurement tool for [target]. If the photo it needs is
/// not taken yet, offers to take it first.
class MeasureOnPhotoButton extends ConsumerWidget {
  const MeasureOnPhotoButton({required this.target, super.key, this.label});

  final PhotoTarget target;

  /// Defaults to "Measure on photo".
  final String? label;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final photo = target.defaultPhoto;
    final taken = ref.read(captureProvider)?.photos[photo] != null;
    if (!taken) {
      final take = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: PulseColors.surfaceRaised,
        builder: (sheet) => _TakePhotoSheet(photo: photo),
      );
      if (take != true || !context.mounted) return;
      final failure = await ref.read(captureProvider.notifier).takePhoto(photo);
      if (!context.mounted) return;
      if (failure != null) {
        showMessage(context, context.l10n.cameraFailed);
        return;
      }
      if (ref.read(captureProvider)?.photos[photo] == null) return; // cancelled
    }
    if (!context.mounted) return;
    await context.push(Routes.measurePhoto(target, photo));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SecondaryButton(
      key: Key('measure-photo-${target.name}'),
      label: label ?? context.l10n.measureOnPhoto,
      icon: Icons.straighten,
      onPressed: () => _open(context, ref),
    );
  }
}

class _TakePhotoSheet extends StatelessWidget {
  const _TakePhotoSheet({required this.photo});
  final PhotoKind photo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(PulseSpace.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PulseSpace.s4,
          children: [
            Text(
              l10n.takePhotoFirst(l10n.photoKind(photo).toLowerCase()),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            PrimaryButton(
              label: l10n.takePhotoAction,
              icon: Icons.photo_camera_outlined,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}
