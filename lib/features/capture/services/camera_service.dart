import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mapskart_capture/core/result.dart';

class CameraFailure extends Failure {
  const CameraFailure(super.code, {super.cause});
}

/// Takes a photo with the rear camera. Ok(null) means the user cancelled.
abstract interface class CameraService {
  Future<Result<Uint8List?, CameraFailure>> takePhoto();
}

class ImagePickerCameraService implements CameraService {
  ImagePickerCameraService([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<Result<Uint8List?, CameraFailure>> takePhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 80,
      );
      return Ok(file == null ? null : await file.readAsBytes());
    } on PlatformException catch (e) {
      return Err(CameraFailure('camera_unavailable', cause: e));
    }
  }
}

final cameraServiceProvider = Provider<CameraService>(
  (ref) => ImagePickerCameraService(),
);
