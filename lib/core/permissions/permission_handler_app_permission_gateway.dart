import 'package:expiro/core/permissions/app_permission_gateway.dart';
import 'package:expiro/core/permissions/app_permission_status.dart';
import 'package:permission_handler/permission_handler.dart';

/// Adapts permission_handler while keeping plugin-specific status values out of features.
final class PermissionHandlerAppPermissionGateway
    implements AppPermissionGateway {
  /// Reads and requests permissions through the supported platform plugin API.
  const PermissionHandlerAppPermissionGateway();

  @override
  Future<AppPermissionStatus> cameraStatus() {
    return _read(Permission.camera);
  }

  @override
  Future<AppPermissionStatus> notificationStatus() {
    return _read(Permission.notification);
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } on Object {
      return false;
    }
  }

  @override
  Future<AppPermissionStatus> requestCamera() async {
    try {
      return _map(await Permission.camera.request());
    } on Object {
      return AppPermissionStatus.unknown;
    }
  }

  Future<AppPermissionStatus> _read(Permission permission) async {
    try {
      return _map(await permission.status);
    } on Object {
      return AppPermissionStatus.unknown;
    }
  }

  AppPermissionStatus _map(PermissionStatus status) {
    if (status.isGranted) {
      return AppPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied) {
      return AppPermissionStatus.permanentlyDenied;
    }
    if (status.isRestricted) {
      return AppPermissionStatus.restricted;
    }
    if (status.isLimited) {
      return AppPermissionStatus.limited;
    }
    if (status.isProvisional) {
      return AppPermissionStatus.provisional;
    }
    if (status.isDenied) {
      return AppPermissionStatus.denied;
    }
    return AppPermissionStatus.unknown;
  }
}
