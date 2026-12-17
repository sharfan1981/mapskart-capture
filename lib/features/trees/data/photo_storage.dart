import 'dart:typed_data';

import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart'
    if (dart.library.io) 'package:mapskart_capture/features/trees/data/photo_storage_io.dart'
    as impl;
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';

/// Stores photo bytes and hands back a key kept on the record.
abstract interface class PhotoStorage {
  Future<Result<String, PersistFailure>> save(Uint8List bytes, String key);
  Future<Uint8List?> load(String key);

  /// Removes the photo stored under [key]. A missing photo is not an
  /// error; one that can't be removed is left behind (it is never read
  /// again).
  Future<void> delete(String key);
}

/// Files in the app's documents folder on phones; memory on the web
/// (web photos last until the tab is closed).
PhotoStorage createPhotoStorage() => impl.createPlatformPhotoStorage();
