import 'dart:typed_data';

import 'package:mapskart_capture/features/trees/data/photo_storage.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';

PhotoStorage createPlatformPhotoStorage() => MemoryPhotoStorage();

class MemoryPhotoStorage implements PhotoStorage {
  final _photos = <String, Uint8List>{};

  @override
  Future<Result<String, PersistFailure>> save(
    Uint8List bytes,
    String key,
  ) async {
    _photos[key] = bytes;
    return Ok(key);
  }

  @override
  Future<Uint8List?> load(String key) async => _photos[key];

  @override
  Future<void> delete(String key) async => _photos.remove(key);
}
