import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/features/scans/services/photo_library_permission_service.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  group('PhotoLibraryPermissionService.ensurePhotoLibraryAccess', () {
    test('returns granted on non-iOS platforms', () async {
      const service = PhotoLibraryPermissionService(
        readStatus: _deniedStatus,
        requestPermission: _deniedStatus,
        isIos: _false,
      );

      final result = await service.ensurePhotoLibraryAccess();

      expect(result, PhotoLibraryPermissionResult.granted);
    });

    test('returns granted when access is limited on iOS', () async {
      const service = PhotoLibraryPermissionService(
        readStatus: _limitedStatus,
        requestPermission: _deniedStatus,
        isIos: _true,
      );

      final result = await service.ensurePhotoLibraryAccess();

      expect(result, PhotoLibraryPermissionResult.granted);
    });

    test('returns settingsRequired on iOS after denial', () async {
      const service = PhotoLibraryPermissionService(
        readStatus: _deniedStatus,
        requestPermission: _deniedStatus,
        isIos: _true,
      );

      final result = await service.ensurePhotoLibraryAccess();

      expect(result, PhotoLibraryPermissionResult.settingsRequired);
    });

    test('returns settingsRequired when permanently denied', () async {
      const service = PhotoLibraryPermissionService(
        readStatus: _permanentlyDeniedStatus,
        requestPermission: _grantedStatus,
        isIos: _true,
      );

      final result = await service.ensurePhotoLibraryAccess();

      expect(result, PhotoLibraryPermissionResult.settingsRequired);
    });

    test('returns restricted when access is restricted', () async {
      const service = PhotoLibraryPermissionService(
        readStatus: _restrictedStatus,
        requestPermission: _grantedStatus,
        isIos: _true,
      );

      final result = await service.ensurePhotoLibraryAccess();

      expect(result, PhotoLibraryPermissionResult.restricted);
    });
  });
}

Future<PermissionStatus> _grantedStatus() async => PermissionStatus.granted;

Future<PermissionStatus> _deniedStatus() async => PermissionStatus.denied;

Future<PermissionStatus> _limitedStatus() async => PermissionStatus.limited;

Future<PermissionStatus> _permanentlyDeniedStatus() async =>
    PermissionStatus.permanentlyDenied;

Future<PermissionStatus> _restrictedStatus() async =>
    PermissionStatus.restricted;

bool _true() => true;

bool _false() => false;
