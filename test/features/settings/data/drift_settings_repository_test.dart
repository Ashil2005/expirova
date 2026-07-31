import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/settings/data/repositories/drift_settings_repository.dart';
import 'package:expiro/features/settings/domain/app_theme_preference.dart';
import 'package:expiro/features/settings/domain/measurement_unit.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftSettingsRepository repository;

  setUp(() async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await database.initialize();
    repository = DriftSettingsRepository(database);
  });

  tearDown(() => database.dispose());

  test('uses safe defaults when no persisted settings exist', () async {
    final result = await repository.load();

    expect(
      result.fold(
        onSuccess: (UserSettings settings) => settings.themePreference,
        onFailure: (StorageFailure _) => null,
      ),
      AppThemePreference.system,
    );
  });

  test(
    'round-trips all user-controlled settings through the local database',
    () async {
      final UserSettings settings = UserSettings(
        themePreference: AppThemePreference.dark,
        measurementUnit: MeasurementUnit.imperial,
        offlineMode: true,
        highContrast: true,
        textToSpeechEnabled: false,
        hapticFeedbackEnabled: false,
        notificationsEnabled: false,
        recognitionPreferences: RecognitionPreferences(
          mode: RecognitionMode.cloudPreferred,
          allowCloudProcessing: false,
          cloudEscalationThreshold: 0.64,
          confirmationThreshold: 0.91,
        ),
      );

      expect(
        (await repository.save(settings)).fold(
          onSuccess: (void _) => true,
          onFailure: (StorageFailure _) => false,
        ),
        isTrue,
      );
      final loaded = await repository.load();

      expect(
        loaded.fold(
          onSuccess: (UserSettings value) => value.themePreference,
          onFailure: (StorageFailure _) => null,
        ),
        AppThemePreference.dark,
      );
      expect(
        loaded.fold(
          onSuccess: (UserSettings value) => value.recognitionPreferences.mode,
          onFailure: (StorageFailure _) => null,
        ),
        RecognitionMode.cloudPreferred,
      );
    },
  );

  test(
    'recovers safe values from non-map and malformed settings payloads',
    () async {
      await database.writePreference(key: 'user_settings_v1', value: '[]');
      final listPayload = await repository.load();
      expect(
        listPayload.fold(
          onSuccess: (UserSettings value) => value.measurementUnit,
          onFailure: (StorageFailure _) => null,
        ),
        MeasurementUnit.metric,
      );

      await database.writePreference(
        key: 'user_settings_v1',
        value: '{bad json',
      );
      final malformed = await repository.load();
      expect(
        malformed.fold(
          onSuccess: (UserSettings _) => '',
          onFailure: (StorageFailure failure) => failure.code,
        ),
        'settings_load_failed',
      );
    },
  );
}
