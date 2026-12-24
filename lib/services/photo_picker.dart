import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Takes or picks photos and prepares them for upload. The app uses this
/// interface so tests can use a fake instead of the camera.
abstract interface class PhotoPicker {
  /// Opens the camera. Returns null when the user cancels.
  Future<Uint8List?> takePhoto();

  /// Opens the gallery to pick up to [max] photos.
  Future<List<Uint8List>> pickFromGallery({required int max});
}

/// [PhotoPicker] that uses the phone's camera and photo gallery.
///
/// Every photo is resized to at most 2048 px on the longest side and saved
/// again as JPEG without its EXIF data, so the exact GPS position where the
/// photo was taken is never uploaded (SRS 3.2.5 and 3.5.2).
class DevicePhotoPicker implements PhotoPicker {
  DevicePhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const _maxSize = 2048.0;

  @override
  Future<Uint8List?> takePhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: _maxSize,
      maxHeight: _maxSize,
    );
    return file == null ? null : _prepare(file.path);
  }

  @override
  Future<List<Uint8List>> pickFromGallery({required int max}) async {
    if (max <= 0) return [];
    final files = max == 1
        ? [
            ?await _picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: _maxSize,
              maxHeight: _maxSize,
            ),
          ]
        : await _picker.pickMultiImage(
            maxWidth: _maxSize,
            maxHeight: _maxSize,
            limit: max,
          );
    return [for (final file in files.take(max)) await _prepare(file.path)];
  }

  /// Turns the photo upright and saves it as a JPEG without EXIF data.
  static Future<Uint8List> _prepare(String path) async {
    final bytes = await FlutterImageCompress.compressWithFile(
      path,
      minWidth: _maxSize.toInt(),
      minHeight: _maxSize.toInt(),
      quality: 85,
      keepExif: false,
    );
    if (bytes == null) throw StateError('Could not read the photo.');
    return bytes;
  }
}
