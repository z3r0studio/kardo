import 'dart:io' show Platform;

import 'package:permission_handler/permission_handler.dart';

enum PhotoLibraryPermissionResult {
  granted,
  denied,
  restricted,
  settingsRequired,
}

typedef PhotoPermissionStatusReader = Future<PermissionStatus> Function();
typedef PhotoPermissionRequester = Future<PermissionStatus> Function();
typedef OpenPhotoSettingsCallback = Future<bool> Function();
typedef IsIosPhotoCallback = bool Function();

class PhotoLibraryPermissionService {
  const PhotoLibraryPermissionService({
    PhotoPermissionStatusReader? readStatus,
    PhotoPermissionRequester? requestPermission,
    OpenPhotoSettingsCallback? openSettings,
    IsIosPhotoCallback? isIos,
  }) : _readStatus = readStatus ?? _readPhotoStatus,
       _requestPermission = requestPermission ?? _requestPhotoPermission,
       _openSettings = openSettings ?? _openAppSettings,
       _isIos = isIos ?? _defaultIsIos;

  final PhotoPermissionStatusReader _readStatus;
  final PhotoPermissionRequester _requestPermission;
  final OpenPhotoSettingsCallback _openSettings;
  final IsIosPhotoCallback _isIos;

  Future<PhotoLibraryPermissionResult> ensurePhotoLibraryAccess() async {
    if (!_isIos()) {
      return PhotoLibraryPermissionResult.granted;
    }

    final status = await _readStatus();
    final immediate = _resolveImmediateStatus(status);
    if (immediate != null) {
      return immediate;
    }

    final result = await _requestPermission();
    return _resolveRequestedStatus(result);
  }

  Future<bool> openSettings() => _openSettings();

  PhotoLibraryPermissionResult? _resolveImmediateStatus(
    PermissionStatus status,
  ) {
    if (status.isGranted || status.isLimited) {
      return PhotoLibraryPermissionResult.granted;
    }

    if (status.isRestricted) {
      return PhotoLibraryPermissionResult.restricted;
    }

    if (status.isPermanentlyDenied) {
      return PhotoLibraryPermissionResult.settingsRequired;
    }

    return null;
  }

  PhotoLibraryPermissionResult _resolveRequestedStatus(
    PermissionStatus status,
  ) {
    if (status.isGranted || status.isLimited) {
      return PhotoLibraryPermissionResult.granted;
    }

    if (status.isRestricted) {
      return PhotoLibraryPermissionResult.restricted;
    }

    return PhotoLibraryPermissionResult.settingsRequired;
  }
}

Future<PermissionStatus> _readPhotoStatus() => Permission.photos.status;

Future<PermissionStatus> _requestPhotoPermission() =>
    Permission.photos.request();

Future<bool> _openAppSettings() => openAppSettings();

bool _defaultIsIos() => Platform.isIOS;
