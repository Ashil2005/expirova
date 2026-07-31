import 'package:expiro/core/config/app_environment.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/core/database/app_database_factory.dart';
import 'package:expiro/core/diagnostics/device_diagnostics_gateway.dart';
import 'package:expiro/core/diagnostics/diagnostics_snapshot.dart';
import 'package:expiro/core/diagnostics/failure_recorder.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/firebase/firebase_runtime_state.dart';
import 'package:expiro/core/network/network_connectivity.dart';
import 'package:expiro/core/permissions/app_permission_gateway.dart';
import 'package:expiro/core/permissions/app_permission_status.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';

/// Collects field-support facts from active adapters without allowing one probe to crash the UI.
final class AppDiagnosticsService {
  /// Creates a report collector around scoped production adapters and their test doubles.
  AppDiagnosticsService({
    required AppEnvironment environment,
    required FirebaseRuntimeState firebaseRuntimeState,
    required NetworkConnectivity connectivity,
    required AppPermissionGateway permissions,
    required DeviceDiagnosticsGateway deviceDiagnostics,
    required NotificationScheduler notificationScheduler,
    required AppDatabase database,
    required FailureRecorder failureRecorder,
  }) : _environment = environment,
       _firebaseRuntimeState = firebaseRuntimeState,
       _connectivity = connectivity,
       _permissions = permissions,
       _deviceDiagnostics = deviceDiagnostics,
       _notificationScheduler = notificationScheduler,
       _database = database,
       _failureRecorder = failureRecorder;

  final AppEnvironment _environment;
  final FirebaseRuntimeState _firebaseRuntimeState;
  final NetworkConnectivity _connectivity;
  final AppPermissionGateway _permissions;
  final DeviceDiagnosticsGateway _deviceDiagnostics;
  final NotificationScheduler _notificationScheduler;
  final AppDatabase _database;
  final FailureRecorder _failureRecorder;

  /// Reads a point-in-time report that remains useful even when individual platform probes fail.
  Future<DiagnosticsSnapshot> collect() async {
    final AppPermissionStatus cameraPermission = await _cameraPermission();
    final AppPermissionStatus notificationPermission =
        await _notificationPermission();
    final String camera = cameraPermission == AppPermissionStatus.granted
        ? await _deviceDiagnostics.inspectCamera()
        : 'Not checked (camera permission: ${_permissionLabel(cameraPermission)})';
    return DiagnosticsSnapshot(
      flavor: _environment.flavor.value,
      apiBaseUrl: _environment.apiBaseUrl.toString(),
      connectivity: await _connectivityStatus(),
      firebase:
          'Enabled: ${_firebaseRuntimeState.enabledByConfiguration}; '
          'initialized: ${_firebaseRuntimeState.initialized}',
      camera: camera,
      barcodeRecognition: await _deviceDiagnostics.inspectBarcodeRecognition(),
      textRecognition: await _deviceDiagnostics.inspectTextRecognition(),
      notificationPermission: _permissionLabel(notificationPermission),
      scheduledReminderCount: await _scheduledReminderCount(),
      databasePath: await _databasePath(),
      schemaVersion: _database.schemaVersion,
      offlineQueueDepth: await _offlineQueueDepth(),
      lastFailure: _lastFailureLabel(_failureRecorder.lastFailure),
    );
  }

  Future<AppPermissionStatus> _cameraPermission() async {
    try {
      return await _permissions.cameraStatus();
    } on Object {
      return AppPermissionStatus.unknown;
    }
  }

  Future<String> _connectivityStatus() async {
    try {
      return await _connectivity.isOnline ? 'Online' : 'Offline';
    } on Object {
      return 'Unknown (connectivity check failed)';
    }
  }

  Future<String> _databasePath() async {
    final String? path = await AppDatabaseFactory.resolvePath();
    return path ?? 'Unavailable (documents directory could not be resolved)';
  }

  String _lastFailureLabel(Failure? failure) {
    if (failure == null) {
      return 'None recorded in this app session';
    }
    final String code = failure.code ?? 'no_code';
    return '${failure.runtimeType}: ${failure.message} (code: $code)';
  }

  Future<AppPermissionStatus> _notificationPermission() async {
    try {
      return await _permissions.notificationStatus();
    } on Object {
      return AppPermissionStatus.unknown;
    }
  }

  Future<String> _offlineQueueDepth() async {
    try {
      return (await _database.countOperationRows()).toString();
    } on Object {
      return 'Unavailable (database query failed)';
    }
  }

  String _permissionLabel(AppPermissionStatus status) {
    return switch (status) {
      AppPermissionStatus.granted => 'Granted',
      AppPermissionStatus.denied => 'Denied',
      AppPermissionStatus.permanentlyDenied => 'Permanently denied',
      AppPermissionStatus.restricted => 'Restricted by device policy',
      AppPermissionStatus.limited => 'Limited',
      AppPermissionStatus.provisional => 'Provisional',
      AppPermissionStatus.unknown => 'Unknown',
    };
  }

  Future<String> _scheduledReminderCount() async {
    final result = await _notificationScheduler.scheduledCount();
    return result.fold(
      onSuccess: (int count) => count.toString(),
      onFailure: (Failure failure) =>
          'Unavailable (${failure.code ?? 'notification_count_failed'})',
    );
  }
}
