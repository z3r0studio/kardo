import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/features/scans/services/camera_permission_service.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  group('CameraPermissionService.ensureCameraAccess', () {
    test('returns granted when permission is already granted', () async {
      const service = CameraPermissionService(
        readStatus: _grantedStatus,
        requestPermission: _deniedStatus,
      );

      final result = await service.ensureCameraAccess();

      expect(result, CameraPermissionResult.granted);
    });

    test('returns denied on Android when user denies request', () async {
      const service = CameraPermissionService(
        readStatus: _deniedStatus,
        requestPermission: _deniedStatus,
        isIos: _false,
      );

      final result = await service.ensureCameraAccess();

      expect(result, CameraPermissionResult.denied);
    });

    test('returns settingsRequired on iOS after denial', () async {
      const service = CameraPermissionService(
        readStatus: _deniedStatus,
        requestPermission: _deniedStatus,
        isIos: _true,
      );

      final result = await service.ensureCameraAccess();

      expect(result, CameraPermissionResult.settingsRequired);
    });

    test('returns settingsRequired when permanently denied', () async {
      const service = CameraPermissionService(
        readStatus: _permanentlyDeniedStatus,
        requestPermission: _grantedStatus,
      );

      final result = await service.ensureCameraAccess();

      expect(result, CameraPermissionResult.settingsRequired);
    });

    test('returns restricted when permission is restricted', () async {
      const service = CameraPermissionService(
        readStatus: _restrictedStatus,
        requestPermission: _grantedStatus,
      );

      final result = await service.ensureCameraAccess();

      expect(result, CameraPermissionResult.restricted);
    });
  });
}

Future<PermissionStatus> _grantedStatus() async => PermissionStatus.granted;

Future<PermissionStatus> _deniedStatus() async => PermissionStatus.denied;

Future<PermissionStatus> _permanentlyDeniedStatus() async =>
    PermissionStatus.permanentlyDenied;

Future<PermissionStatus> _restrictedStatus() async =>
    PermissionStatus.restricted;

bool _true() => true;

bool _false() => false;
