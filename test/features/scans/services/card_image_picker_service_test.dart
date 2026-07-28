import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kardo_contact_scanner/features/scans/services/card_image_picker_service.dart';

void main() {
  group('CardImagePickerService.pickImagePath', () {
    test('copies picked image into app storage before returning the path', () async {
      final sourceRoot = await Directory.systemTemp.createTemp('kardo_source_');
      final docsRoot = await Directory.systemTemp.createTemp('kardo_docs_');
      addTearDown(() async {
        if (await sourceRoot.exists()) {
          await sourceRoot.delete(recursive: true);
        }
        if (await docsRoot.exists()) {
          await docsRoot.delete(recursive: true);
        }
      });

      final sourceFile = File('${sourceRoot.path}/picked-card.png');
      await sourceFile.writeAsString('image-bytes');

      final service = CardImagePickerService(
        pickImage: (_) async => XFile(sourceFile.path),
        documentsDirectory: () async => docsRoot,
        storedFileName: (_) => 'saved-card.png',
      );

      final storedPath = await service.pickImagePath(CardImageSource.gallery);

      expect(storedPath, '${docsRoot.path}/scan_images/saved-card.png');
      expect(await File(storedPath!).exists(), isTrue);
      expect(await File(storedPath).readAsString(), 'image-bytes');
    });

    test('returns null when user does not pick an image', () async {
      final docsRoot = await Directory.systemTemp.createTemp('kardo_docs_');
      addTearDown(() async {
        if (await docsRoot.exists()) {
          await docsRoot.delete(recursive: true);
        }
      });

      final service = CardImagePickerService(
        pickImage: (_) async => null,
        documentsDirectory: () async => docsRoot,
      );

      final storedPath = await service.pickImagePath(CardImageSource.gallery);

      expect(storedPath, isNull);
    });
  });
}
