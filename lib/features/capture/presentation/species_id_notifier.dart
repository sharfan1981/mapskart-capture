import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/clock.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/services/camera_service.dart';
import 'package:mapskart_capture/features/capture/services/species_identifier.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// State of leaf-photo identification on the species step.
class SpeciesIdState {
  const SpeciesIdState({
    this.busy = false,
    this.leafPhotoKey,
    this.suggestions,
    this.errorCode,
  });

  final bool busy;
  final String? leafPhotoKey;

  /// Null until an identification has run.
  final List<SpeciesSuggestion>? suggestions;
  final String? errorCode;
}

class SpeciesIdNotifier extends Notifier<SpeciesIdState> {
  @override
  SpeciesIdState build() => const SpeciesIdState();

  /// Takes a leaf photo and asks Pl@ntNet for suggestions.
  Future<void> identify() async {
    final record = ref.read(captureProvider);
    if (record == null) return;
    state = SpeciesIdState(busy: true, leafPhotoKey: state.leafPhotoKey);
    final shot = await ref.read(cameraServiceProvider).takePhoto();
    if (!ref.mounted) return;
    final bytes = switch (shot) {
      Ok(:final value) => value,
      Err() => null,
    };
    if (bytes == null) {
      state = SpeciesIdState(
        leafPhotoKey: state.leafPhotoKey,
        errorCode: shot is Err ? 'camera' : null,
      );
      return;
    }
    final now = ref.read(clockProvider).now();
    final key = photoKey(record.id, PhotoKind.leaf, now);
    final stored = await ref.read(photoStorageProvider).save(bytes, key);
    if (!ref.mounted) return;
    if (stored is Err) {
      // Nothing was stored: the record keeps its old photo and check.
      state = SpeciesIdState(
        leafPhotoKey: state.leafPhotoKey,
        errorCode: 'save',
      );
      return;
    }
    ref.invalidate(photoBytesProvider(key));
    // The record keeps the new photo even if the check below fails. A check
    // describes the photo it was run on, so the old one goes.
    ref
        .read(captureProvider.notifier)
        .edit(
          (r) => r.copyWith(
            photos: {...r.photos, PhotoKind.leaf: key},
            plantNetCheck: null,
          ),
        );
    final result = await ref
        .read(speciesIdentifierProvider)
        .identifyLeaf(bytes);
    if (!ref.mounted) return;
    // A real answer (even "no match") becomes the new photo's check.
    if (result case Ok(:final value)) {
      ref
          .read(captureProvider.notifier)
          .edit(
            (r) => r.copyWith(
              plantNetCheck: PlantNetCheck(
                organs: const ['leaf'],
                matches: value,
                at: now.toUtc(),
              ),
            ),
          );
    }
    state = switch (result) {
      Ok(:final value) => SpeciesIdState(leafPhotoKey: key, suggestions: value),
      Err(:final failure) => SpeciesIdState(
        leafPhotoKey: key,
        errorCode: failure.code,
      ),
    };
  }
}

final NotifierProvider<SpeciesIdNotifier, SpeciesIdState> speciesIdProvider =
    NotifierProvider.autoDispose<SpeciesIdNotifier, SpeciesIdState>(
      SpeciesIdNotifier.new,
    );
