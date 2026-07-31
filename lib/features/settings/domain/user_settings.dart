import '../../recognition/domain/recognition_mode.dart';
import '../../recognition/domain/recognition_preferences.dart';
import 'app_theme_preference.dart';
import 'measurement_unit.dart';

/// Holds durable user choices that influence privacy, presentation, and recognition routing.
final class UserSettings {
  /// Creates immutable settings so feature screens cannot mutate shared configuration accidentally.
  UserSettings({
    required this.themePreference,
    required this.measurementUnit,
    required this.offlineMode,
    required this.highContrast,
    required this.textToSpeechEnabled,
    required this.hapticFeedbackEnabled,
    required this.notificationsEnabled,
    required this.recognitionPreferences,
  });

  /// Supplies privacy-preserving defaults for first launch and failed preference recovery.
  factory UserSettings.defaults() {
    return UserSettings(
      themePreference: AppThemePreference.system,
      measurementUnit: MeasurementUnit.metric,
      offlineMode: false,
      highContrast: false,
      textToSpeechEnabled: true,
      hapticFeedbackEnabled: true,
      notificationsEnabled: true,
      recognitionPreferences: RecognitionPreferences(
        mode: RecognitionMode.balanced,
        allowCloudProcessing: true,
        cloudEscalationThreshold: 0.78,
        confirmationThreshold: 0.8,
      ),
    );
  }

  /// Selects the app brightness policy independently of the platform UI toolkit.
  final AppThemePreference themePreference;

  /// Stores the user-facing measurement convention.
  final MeasurementUnit measurementUnit;

  /// Prevents image-derived data from using the cloud path when explicitly enabled.
  final bool offlineMode;

  /// Requests stronger visual contrast across supported presentation surfaces.
  final bool highContrast;

  /// Enables spoken scan outcome readouts for hands-busy shopping situations.
  final bool textToSpeechEnabled;

  /// Enables a tactile success cue after a useful scan result.
  final bool hapticFeedbackEnabled;

  /// Allows expiry reminders to schedule local platform notifications.
  final bool notificationsEnabled;

  /// Supplies the dual-path routing thresholds selected by this user.
  final RecognitionPreferences recognitionPreferences;

  /// Returns a changed immutable settings value suitable for optimistic UI updates.
  UserSettings copyWith({
    AppThemePreference? themePreference,
    MeasurementUnit? measurementUnit,
    bool? offlineMode,
    bool? highContrast,
    bool? textToSpeechEnabled,
    bool? hapticFeedbackEnabled,
    bool? notificationsEnabled,
    RecognitionPreferences? recognitionPreferences,
  }) {
    return UserSettings(
      themePreference: themePreference ?? this.themePreference,
      measurementUnit: measurementUnit ?? this.measurementUnit,
      offlineMode: offlineMode ?? this.offlineMode,
      highContrast: highContrast ?? this.highContrast,
      textToSpeechEnabled: textToSpeechEnabled ?? this.textToSpeechEnabled,
      hapticFeedbackEnabled:
          hapticFeedbackEnabled ?? this.hapticFeedbackEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      recognitionPreferences:
          recognitionPreferences ?? this.recognitionPreferences,
    );
  }
}
