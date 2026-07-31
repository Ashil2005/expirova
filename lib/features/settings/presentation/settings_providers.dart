import 'dart:async';

import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/presentation/inventory_providers.dart';
import 'package:expiro/features/settings/data/repositories/drift_settings_repository.dart';
import 'package:expiro/features/settings/data/services/inventory_export_service.dart';
import 'package:expiro/features/settings/domain/settings_repository.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies persisted settings after the local database has initialized.
final FutureProvider<SettingsRepository> settingsRepositoryProvider =
    FutureProvider<SettingsRepository>((Ref ref) async {
      return DriftSettingsRepository(
        await ref.watch(appDatabaseProvider.future),
      );
    });

/// Holds the optimistically applied settings snapshot and persists it in the background.
final StateNotifierProvider<UserSettingsController, UserSettings>
userSettingsControllerProvider =
    StateNotifierProvider<UserSettingsController, UserSettings>((Ref ref) {
      return UserSettingsController(
        ref.watch(settingsRepositoryProvider.future),
      );
    });

/// Supplies a locally generated inventory export without granting broad file-system access.
final FutureProvider<InventoryExportService> inventoryExportServiceProvider =
    FutureProvider<InventoryExportService>((Ref ref) async {
      return InventoryExportService(
        await ref.watch(inventoryRepositoryProvider.future),
      );
    });

/// Coordinates persistent settings updates without exposing SQLite or exceptions to screens.
final class UserSettingsController extends StateNotifier<UserSettings> {
  /// Starts with safe defaults so the first frame never waits on local storage.
  UserSettingsController(this._repositoryFuture)
    : super(UserSettings.defaults()) {
    unawaited(_restore());
  }

  final Future<SettingsRepository> _repositoryFuture;

  /// Replaces the active snapshot immediately and reports persistence failures explicitly.
  Future<Result<void, StorageFailure>> update(UserSettings next) async {
    final UserSettings previous = state;
    state = next;
    final SettingsRepository repository = await _repositoryFuture;
    final Result<void, StorageFailure> result = await repository.save(next);
    result.fold(
      onSuccess: (void _) => null,
      onFailure: (StorageFailure _) {
        state = previous;
      },
    );
    return result;
  }

  Future<void> _restore() async {
    final SettingsRepository repository = await _repositoryFuture;
    final Result<UserSettings, StorageFailure> result = await repository.load();
    result.fold(
      onSuccess: (UserSettings settings) {
        if (mounted) {
          state = settings;
        }
      },
      onFailure: (StorageFailure _) => null,
    );
  }
}
