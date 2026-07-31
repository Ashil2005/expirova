import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'user_settings.dart';

/// Declares settings persistence without coupling domain or UI to SQLite details.
abstract interface class SettingsRepository {
  /// Loads user choices, returning safe defaults when no persisted record exists.
  Future<Result<UserSettings, StorageFailure>> load();

  /// Saves a complete immutable settings snapshot atomically from the user's perspective.
  Future<Result<void, StorageFailure>> save(UserSettings settings);
}
