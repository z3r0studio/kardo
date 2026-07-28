import 'dart:io' show Platform;

import 'package:permission_handler/permission_handler.dart';

enum CameraPermissionResult { granted, denied, restricted, settingsRequired }

typedef PermissionStatusReader = Future<PermissionStatus> Function();
typedef PermissionRequester = Future<PermissionStatus> Function();
typedef OpenSettingsCallback = Future<bool> Function();
typedef IsIosCallback = bool Function();

class CameraPermissionService {
  const CameraPermissionService({
    PermissionStatusReader? readStatus,
    PermissionRequester? requestPermission,
    OpenSettingsCallback? openSettings,
    IsIosCallback? isIos,
  }) : _readStatus = readStatus ?? _readCameraStatus,
       _requestPermission = requestPermission ?? _requestCameraPermission,
       _openSettings = openSettings ?? _openAppSettings,
       _isIos = isIos ?? _defaultIsIos;

  final PermissionStatusReader _readStatus;
  final PermissionRequester _requestPermission;
  final OpenSettingsCallback _openSettings;
  final IsIosCallback _isIos;

  Future<CameraPermissionResult> ensureCameraAccess() async {
    final status = await _readStatus();
    final immediate = _resolveImmediateStatus(status);
    if (immediate != null) {
      return immediate;
    }

    final result = await _requestPermission();
    return _resolveRequestedStatus(result, isIos: _isIos());
  }

  Future<bool> openSettings() => _openSettings();

  CameraPermissionResult? _resolveImmediateStatus(PermissionStatus status) {
    if (status.isGranted) {
      return CameraPermissionResult.granted;
    }

    if (status.isRestricted) {
      return CameraPermissionResult.restricted;
    }

    if (status.isPermanentlyDenied) {
      return CameraPermissionResult.settingsRequired;
    }

    return null;
  }

  CameraPermissionResult _resolveRequestedStatus(
    PermissionStatus status, {
    required bool isIos,
  }) {
    if (status.isGranted) {
      return CameraPermissionResult.granted;
    }

    if (status.isRestricted) {
      return CameraPermissionResult.restricted;
    }

    if (status.isPermanentlyDenied || isIos) {
      return CameraPermissionResult.settingsRequired;
    }

    return CameraPermissionResult.denied;
  }
}

Future<PermissionStatus> _readCameraStatus() => Permission.camera.status;

Future<PermissionStatus> _requestCameraPermission() =>
    Permission.camera.request();

Future<bool> _openAppSettings() => openAppSettings();

bool _defaultIsIos() => Platform.isIOS;
