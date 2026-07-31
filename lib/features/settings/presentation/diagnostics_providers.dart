import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/di/app_environment_provider.dart';
import 'package:expiro/core/di/failure_recorder_provider.dart';
import 'package:expiro/core/di/firebase_runtime_provider.dart';
import 'package:expiro/core/di/network_providers.dart';
import 'package:expiro/core/di/permission_providers.dart';
import 'package:expiro/core/diagnostics/app_diagnostics_service.dart';
import 'package:expiro/core/diagnostics/device_diagnostics_gateway.dart';
import 'package:expiro/core/diagnostics/diagnostics_snapshot.dart';
import 'package:expiro/core/diagnostics/flutter_device_diagnostics_gateway.dart';
import 'package:expiro/features/reminders/presentation/reminder_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies real plugin inspections while allowing widget tests to substitute a safe fake.
final Provider<DeviceDiagnosticsGateway> deviceDiagnosticsGatewayProvider =
    Provider<DeviceDiagnosticsGateway>((Ref ref) {
      return const FlutterDeviceDiagnosticsGateway();
    });

/// Collects fresh device facts whenever the diagnostics screen is opened or refreshed.
final FutureProvider<DiagnosticsSnapshot> diagnosticsSnapshotProvider =
    FutureProvider<DiagnosticsSnapshot>((Ref ref) async {
      final AppDiagnosticsService service = AppDiagnosticsService(
        environment: ref.watch(appEnvironmentProvider),
        firebaseRuntimeState: ref.watch(firebaseRuntimeStateProvider),
        connectivity: ref.watch(networkConnectivityProvider),
        permissions: ref.watch(appPermissionGatewayProvider),
        deviceDiagnostics: ref.watch(deviceDiagnosticsGatewayProvider),
        notificationScheduler: ref.watch(notificationSchedulerProvider),
        database: await ref.watch(appDatabaseProvider.future),
        failureRecorder: ref.watch(failureRecorderProvider),
      );
      return service.collect();
    });
