import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

enum CardImageSource { camera, gallery }

class CardImagePermissionDeniedException implements Exception {
  const CardImagePermissionDeniedException(this.source);

  final CardImageSource source;

  @override
  String toString() => '${source.name} permission was denied.';
}

class CardImageAccessRestrictedException implements Exception {
  const CardImageAccessRestrictedException(this.source);

  final CardImageSource source;

  @override
  String toString() => '${source.name} access is restricted on this device.';
}

class CardImageUnavailableException implements Exception {
  const CardImageUnavailableException(this.source);

  final CardImageSource source;

  @override
  String toString() => '${source.name} is unavailable on this device.';
}

class CardImagePickFailedException implements Exception {
  const CardImagePickFailedException(this.source);

  final CardImageSource source;

  @override
  String toString() => 'Picking an image from ${source.name} failed.';
}

class CardImagePickerService {
  CardImagePickerService({
    ImagePicker? picker,
    Future<XFile?> Function(ImageSource source)? pickImage,
    Future<Directory> Function()? documentsDirectory,
    String Function(String sourcePath)? storedFileName,
  }) : _picker = picker ?? ImagePicker(),
       _pickImage = pickImage,
       _documentsDirectory =
           documentsDirectory ?? getApplicationDocumentsDirectory,
       _storedFileName = storedFileName ?? _defaultStoredFileName;

  final ImagePicker _picker;
  final Future<XFile?> Function(ImageSource source)? _pickImage;
  final Future<Directory> Function() _documentsDirectory;
  final String Function(String sourcePath) _storedFileName;

  Future<String?> pickImagePath(CardImageSource source) async {
    try {
      final pickerSource = source == CardImageSource.camera
          ? ImageSource.camera
          : ImageSource.gallery;
      final pickedFile = await (_pickImage != null
          ? _pickImage(pickerSource)
          : _picker.pickImage(
              source: pickerSource,
              imageQuality: 90,
              maxWidth: 2400,
            ));

      if (pickedFile == null) {
        return null;
      }

      return _storePickedImage(pickedFile);
    } on PlatformException catch (error) {
      throw _mapPlatformException(error, source);
    } catch (_) {
      throw CardImagePickFailedException(source);
    }
  }

  Future<String> _storePickedImage(XFile pickedFile) async {
    final documentsDirectory = await _documentsDirectory();
    final scansDirectory = Directory(
      p.join(documentsDirectory.path, 'scan_images'),
    );
    if (!await scansDirectory.exists()) {
      await scansDirectory.create(recursive: true);
    }

    final targetPath = p.join(
      scansDirectory.path,
      _storedFileName(pickedFile.path),
    );

    await File(pickedFile.path).copy(targetPath);
    return targetPath;
  }

  static String _defaultStoredFileName(String sourcePath) {
    final extension = p.extension(sourcePath).trim().isEmpty
        ? '.jpg'
        : p.extension(sourcePath);
    return 'scan_${DateTime.now().microsecondsSinceEpoch}$extension';
  }

  Exception _mapPlatformException(
    PlatformException error,
    CardImageSource source,
  ) {
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();

    if (code.contains('access_denied')) {
      return CardImagePermissionDeniedException(source);
    }

    if (code.contains('access_restricted')) {
      return CardImageAccessRestrictedException(source);
    }

    if (code.contains('camera_unavailable') ||
        code.contains('no_available_camera') ||
        message.contains('no camera available')) {
      return CardImageUnavailableException(source);
    }

    return CardImagePickFailedException(source);
  }
}
