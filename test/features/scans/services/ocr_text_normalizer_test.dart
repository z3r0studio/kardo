import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/features/scans/services/ocr_text_normalizer.dart';

void main() {
  group('OcrTextNormalizer', () {
    test('repairs common OCR token splits', () {
      const normalizer = OcrTextNormalizer();

      final normalized = normalizer.normalize('''
ACME GROUP | John Doe
Senior Engineer
john @ acme . com
www . acme . com
+234
8012345678
''');

      expect(normalized, contains('john@acme.com'));
      expect(normalized, contains('www.acme.com'));
      expect(normalized, contains('+234 8012345678'));
      expect(normalized, isNot(contains(' | ')));
    });
  });
}
