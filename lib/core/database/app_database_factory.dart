import 'package:drift_flutter/drift_flutter.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the platform-appropriate Drift connection used by the production app.
final class AppDatabaseFactory {
  /// Prevents instantiation because opening is exposed as a named factory.
  const AppDatabaseFactory._();

  /// Names the one local authority file so diagnostics and Drift resolve the same target.
  static const String databaseName = 'expiro';

  /// Opens and initializes the durable database before it enters dependency injection.
  static Future<AppDatabase> open() async {
    final AppDatabase database = AppDatabase(driftDatabase(name: databaseName));
    await database.initialize();
    return database;
  }

  /// Resolves the expected native Drift path for a copyable, device-specific diagnostic report.
  static Future<String?> resolvePath() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      return '${directory.path}/$databaseName.sqlite';
    } on Object {
      return null;
    }
  }
}
