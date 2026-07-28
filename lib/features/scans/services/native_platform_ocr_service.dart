import 'package:flutter/services.dart';

import '../domain/ocr_result.dart';
import 'ocr_service.dart';

class NativePlatformOcrService implements OcrService {
  static const MethodChannel _channel = MethodChannel(
    'com.kardo.kardo_contact_scanner/ocr',
  );

  @override
  Future<OcrResult> recognizeText(String imagePath) async {
    final response = await _invokeRecognizeText(imagePath);

    if (response == null) {
      throw const OcrPlatformException('OCR returned no result.');
    }

    final text = (response['text'] as String? ?? '').trim();
    final lineCount = switch (response['lineCount']) {
      final int value => value,
      final num value => value.toInt(),
      _ => 0,
    };

    return OcrResult(text: text, lineCount: lineCount);
  }

  Future<Map<String, dynamic>?> _invokeRecognizeText(String imagePath) async {
    try {
      return await _channel.invokeMapMethod<String, dynamic>(
        'recognizeText',
        <String, Object?>{'imagePath': imagePath},
      );
    } on PlatformException catch (error) {
      throw OcrPlatformException(error.message ?? 'Text recognition failed.');
    }
  }
}

class OcrPlatformException implements Exception {
  const OcrPlatformException(this.message);

  final String message;

  @override
  String toString() => message;
}
