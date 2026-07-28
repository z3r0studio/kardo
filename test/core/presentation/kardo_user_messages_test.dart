import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/core/presentation/kardo_user_messages.dart';
import 'package:kardo_contact_scanner/features/scans/services/card_image_picker_service.dart';

void main() {
  group('describeCardImagePickError', () {
    test('returns camera permission guidance', () {
      final message = describeCardImagePickError(
        const CardImagePermissionDeniedException(CardImageSource.camera),
        CardImageSource.camera,
      );

      expect(message, 'Allow Camera access before scanning a card.');
    });

    test('returns gallery permission guidance', () {
      final message = describeCardImagePickError(
        const CardImagePermissionDeniedException(CardImageSource.gallery),
        CardImageSource.gallery,
      );

      expect(message, 'Allow Photos access before picking a card image.');
    });

    test('returns camera unavailable guidance', () {
      final message = describeCardImagePickError(
        const CardImageUnavailableException(CardImageSource.camera),
        CardImageSource.camera,
      );

      expect(
        message,
        'This device does not have a camera available right now.',
      );
    });

    test('falls back to generic import failure message', () {
      final message = describeCardImagePickError(
        const CardImagePickFailedException(CardImageSource.gallery),
        CardImageSource.gallery,
      );

      expect(message, 'That card photo could not be imported. Try again.');
    });
  });
}
