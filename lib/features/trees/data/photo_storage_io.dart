import 'dart:io';
import 'dart:typed_data';

import 'package:mapskart_capture/features/trees/data/photo_storage.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:path_provider/path_provider.dart';

PhotoStorage createPlatformPhotoStorage() => FilePhotoStorage();

class FilePhotoStorage implements PhotoStorage {
  Future<File> _file(String key) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/photos/$key.jpg');
  }

  @override
  Future<Result<String, PersistFailure>> save(
    Uint8List bytes,
    String key,
  ) async {
    try {
      final file = await _file(key);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      return Ok(key);
    } on FileSystemException catch (e) {
      return Err(PersistFailure('photo_write_failed', cause: e));
    }
  }

  @override
  Future<Uint8List?> load(String key) async {
    final file = await _file(key);
    return file.existsSync() ? await file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String key) async {
    try {
      final file = await _file(key);
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // Left behind: no record points at it any more.
    }
  }
}
