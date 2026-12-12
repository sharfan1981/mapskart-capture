import 'dart:typed_data';

import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/features/trees/data/photo_storage_memory.dart'
    if (dart.library.io) 'package:mapskart_capture/features/trees/data/photo_storage_io.dart'
    as impl;
import 'package:mapskart_capture/features/trees/data/tree_store.dart';

/// Stores photo bytes and hands back a key kept on the record.
abstract interface class PhotoStorage {
  Future<Result<String, PersistFailure>> save(Uint8List bytes, String key);
  Future<Uint8List?> load(String key);
}

/// Files in the app's documents folder on phones; memory on the web
/// (web photos last until the tab is closed).
PhotoStorage createPhotoStorage() => impl.createPlatformPhotoStorage();
