import 'package:firebase_core/firebase_core.dart';

/// Builds optional Firebase initialization options from compile-time environment values.
final class FirebaseRuntimeOptions {
  /// Creates a value object that can be supplied to Firebase without committing project IDs.
  const FirebaseRuntimeOptions({
    required this.apiKey,
    required this.appId,
    required this.messagingSenderId,
    required this.projectId,
    this.storageBucket = '',
  });

  /// Reads optional Firebase values from Dart defines for locally configured builds and CI.
  factory FirebaseRuntimeOptions.fromDartDefines() {
    const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const String appId = String.fromEnvironment('FIREBASE_APP_ID');
    const String messagingSenderId = String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    );
    const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const String storageBucket = String.fromEnvironment(
      'FIREBASE_STORAGE_BUCKET',
    );
    return const FirebaseRuntimeOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      storageBucket: storageBucket,
    );
  }

  /// Stores the Firebase Web API key or Android/iOS equivalent app configuration value.
  final String apiKey;

  /// Stores the platform-specific Firebase application identifier.
  final String appId;

  /// Stores the project sender identifier required by Firebase Messaging.
  final String messagingSenderId;

  /// Stores the Firebase project identifier.
  final String projectId;

  /// Stores an optional Firebase Storage bucket name.
  final String storageBucket;

  /// Indicates that every required runtime field is available for explicit initialization.
  bool get isConfigured =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  /// Returns explicit Firebase options or null to permit configured native defaults.
  FirebaseOptions? get firebaseOptions {
    if (!isConfigured) {
      return null;
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      storageBucket: storageBucket.isEmpty ? null : storageBucket,
    );
  }
}
