import 'package:drift_flutter/drift_flutter.dart';
import 'package:expiro/core/database/app_database.dart';

/// Opens the platform-appropriate Drift connection used by the production app.
final class AppDatabaseFactory {
  /// Prevents instantiation because opening is exposed as a named factory.
  const AppDatabaseFactory._();

  /// Opens and initializes the durable database before it enters dependency injection.
  static Future<AppDatabase> open() async {
    final AppDatabase database = AppDatabase(driftDatabase(name: 'expiro'));
    await database.initialize();
    return database;
  }
}
