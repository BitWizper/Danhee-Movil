import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Resultado simplificado de una solicitud de permiso.
enum PermissionAccess {
  granted,
  limited,
  denied,
  permanentlyDenied,
  restricted,
}

/// Solicita en tiempo de ejecución los permisos de cámara y galería.
///
/// En web y escritorio no hay permisos de sistema que solicitar, por lo que
/// se considera concedido (el navegador o el sistema preguntan al usar la
/// función).
class PermissionService {
  bool get _usesRuntimePermissions =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<PermissionAccess> requestCameraAccess() async {
    if (!_usesRuntimePermissions) return PermissionAccess.granted;
    return _map(await Permission.camera.request());
  }

  Future<PermissionAccess> requestGalleryAccess() async {
    if (!_usesRuntimePermissions) return PermissionAccess.granted;

    // iOS y Android 13+ (READ_MEDIA_IMAGES).
    final photos = await Permission.photos.request();
    if (photos.isGranted || photos.isLimited) return _map(photos);

    // Android 12 o anterior (READ_EXTERNAL_STORAGE).
    if (defaultTargetPlatform == TargetPlatform.android &&
        !photos.isPermanentlyDenied) {
      final storage = await Permission.storage.request();
      if (storage.isGranted) return PermissionAccess.granted;
      return _map(storage);
    }
    return _map(photos);
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }

  PermissionAccess _map(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
      case PermissionStatus.provisional:
        return PermissionAccess.granted;
      case PermissionStatus.limited:
        return PermissionAccess.limited;
      case PermissionStatus.permanentlyDenied:
        return PermissionAccess.permanentlyDenied;
      case PermissionStatus.restricted:
        return PermissionAccess.restricted;
      case PermissionStatus.denied:
        return PermissionAccess.denied;
    }
  }
}
