import '../domain/ocr_result.dart';

abstract class OcrService {
  Future<OcrResult> recognizeText(String imagePath);
}
