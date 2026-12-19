import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Cross-platform picked receipt image payload (safe on Android, iOS, Desktop, and Web).
final class PickedReceiptImage {
  final String path;
  final String name;
  final Uint8List? bytes;
  final ImageSource source;

  const PickedReceiptImage({
    required this.path,
    required this.name,
    this.bytes,
    this.source = ImageSource.gallery,
  });
}

/// Typed exception surfaced when image selection fails (e.g., permission denied).
final class ReceiptImagePickerException implements Exception {
  final String message;

  const ReceiptImagePickerException(this.message);

  @override
  String toString() => 'ReceiptImagePickerException: $message';
}

/// Abstraction over platform image picking so OCR scanner stays unit/widget testable.
abstract interface class ReceiptImagePicker {
  Future<PickedReceiptImage?> pickImage(ImageSource source);
}

/// Production [ReceiptImagePicker] backed by `package:image_picker`.
class ImagePickerReceiptService implements ReceiptImagePicker {
  ImagePickerReceiptService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedReceiptImage?> pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return null;

      Uint8List? bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (_) {
        bytes = null;
      }

      return PickedReceiptImage(
        path: file.path,
        name: file.name,
        bytes: bytes,
        source: source,
      );
    } on PlatformException catch (e) {
      throw ReceiptImagePickerException(
        e.message ?? 'Could not access ${source.name}.',
      );
    }
  }
}
