import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/services/camera_service.dart';
import 'package:mapskart_capture/features/capture/services/species_identifier.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';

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
    final key = '${record.id}-leaf';
    await ref.read(photoStorageProvider).save(bytes, key);
    ref.invalidate(photoBytesProvider(key));
    final result = await ref
        .read(speciesIdentifierProvider)
        .identifyLeaf(bytes);
    if (!ref.mounted) return;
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
