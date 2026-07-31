import 'package:expiro/core/permissions/app_permission_status.dart';

/// Keeps platform permission APIs replaceable so denial states remain testable.
abstract interface class AppPermissionGateway {
  /// Reads camera access without showing an operating-system prompt.
  Future<AppPermissionStatus> cameraStatus();

  /// Requests camera access only after the scanner explains why it is needed.
  Future<AppPermissionStatus> requestCamera();

  /// Reads notification access before a user schedules their first reminder.
  Future<AppPermissionStatus> notificationStatus();

  /// Opens the system app-settings page when a prompt can no longer be shown.
  Future<bool> openSettings();
}
