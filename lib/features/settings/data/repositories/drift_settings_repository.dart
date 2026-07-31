import 'dart:convert';

import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/settings/domain/app_theme_preference.dart';
import 'package:expiro/features/settings/domain/measurement_unit.dart';
import 'package:expiro/features/settings/domain/settings_repository.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';

/// Persists user choices in the Drift-backed key-value table without exposing JSON to UI.
final class DriftSettingsRepository implements SettingsRepository {
  /// Creates a settings repository over the locally authoritative application database.
  DriftSettingsRepository(this._database);

  static const String _key = 'user_settings_v1';
  final AppDatabase _database;

  @override
  Future<Result<UserSettings, StorageFailure>> load() async {
    try {
      final String? encoded = await _database.readPreference(_key);
      if (encoded == null) {
        return Success<UserSettings, StorageFailure>(UserSettings.defaults());
      }
      return Success<UserSettings, StorageFailure>(_decode(encoded));
    } on Object {
      return const FailureResult<UserSettings, StorageFailure>(
        StorageFailure(
          message: 'Settings could not be restored; safe defaults are active.',
          code: 'settings_load_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> save(UserSettings settings) async {
    try {
      await _database.writePreference(key: _key, value: _encode(settings));
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'Settings could not be saved on this device.',
          code: 'settings_save_failed',
        ),
      );
    }
  }

  String _encode(UserSettings settings) {
    return jsonEncode(<String, Object>{
      'theme': settings.themePreference.storageValue,
      'unit': settings.measurementUnit.storageValue,
      'offlineMode': settings.offlineMode,
      'highContrast': settings.highContrast,
      'textToSpeech': settings.textToSpeechEnabled,
      'hapticFeedback': settings.hapticFeedbackEnabled,
      'notifications': settings.notificationsEnabled,
      'recognitionMode': settings.recognitionPreferences.mode.name,
      'allowCloud': settings.recognitionPreferences.allowCloudProcessing,
      'escalationThreshold':
          settings.recognitionPreferences.cloudEscalationThreshold,
      'confirmationThreshold':
          settings.recognitionPreferences.confirmationThreshold,
    });
  }

  UserSettings _decode(String encoded) {
    final Object decoded = jsonDecode(encoded) as Object;
    if (decoded is! Map<String, Object?>) {
      return UserSettings.defaults();
    }
    final UserSettings defaults = UserSettings.defaults();
    final RecognitionPreferences defaultsRecognition =
        defaults.recognitionPreferences;
    return UserSettings(
      themePreference: AppThemePreference.fromStorageValue(
        decoded['theme'] as String? ?? defaults.themePreference.storageValue,
      ),
      measurementUnit: MeasurementUnit.fromStorageValue(
        decoded['unit'] as String? ?? defaults.measurementUnit.storageValue,
      ),
      offlineMode: decoded['offlineMode'] as bool? ?? defaults.offlineMode,
      highContrast: decoded['highContrast'] as bool? ?? defaults.highContrast,
      textToSpeechEnabled:
          decoded['textToSpeech'] as bool? ?? defaults.textToSpeechEnabled,
      hapticFeedbackEnabled:
          decoded['hapticFeedback'] as bool? ?? defaults.hapticFeedbackEnabled,
      notificationsEnabled:
          decoded['notifications'] as bool? ?? defaults.notificationsEnabled,
      recognitionPreferences: RecognitionPreferences(
        mode: _modeFromName(
          decoded['recognitionMode'] as String? ??
              defaultsRecognition.mode.name,
        ),
        allowCloudProcessing:
            decoded['allowCloud'] as bool? ??
            defaultsRecognition.allowCloudProcessing,
        cloudEscalationThreshold:
            (decoded['escalationThreshold'] as num?)?.toDouble() ??
            defaultsRecognition.cloudEscalationThreshold,
        confirmationThreshold:
            (decoded['confirmationThreshold'] as num?)?.toDouble() ??
            defaultsRecognition.confirmationThreshold,
      ),
    );
  }

  RecognitionMode _modeFromName(String name) {
    return RecognitionMode.values.firstWhere(
      (RecognitionMode mode) => mode.name == name,
      orElse: () => RecognitionMode.balanced,
    );
  }
}
