import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'receipt_image_picker_service.dart';

/// Native mobile (Android/iOS) text recognizer powered by Google ML Kit.
///
/// Returns `null` on Desktop hosts (`flutter test` / Windows / macOS / Linux)
/// or when the image file does not exist on disk.
Future<String?> recognizeReceiptTextPlatform(PickedReceiptImage image) async {
  if (!Platform.isAndroid && !Platform.isIOS) {
    return null;
  }

  final path = image.path.trim();
  if (path.isEmpty || !File(path).existsSync()) {
    return null;
  }

  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final inputImage = InputImage.fromFilePath(path);
    final recognized = await recognizer.processImage(inputImage);
    final text = recognized.text.trim();
    return text.isEmpty ? null : text;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  } catch (_) {
    return null;
  } finally {
    try {
      await recognizer.close();
    } catch (_) {
      // Ignore cleanup errors on unsupported hosts.
    }
  }
}
