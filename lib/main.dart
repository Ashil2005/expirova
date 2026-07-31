import 'package:expiro/app/expiro_app.dart';
import 'package:expiro/core/config/app_environment.dart';
import 'package:expiro/core/di/app_environment_provider.dart';
import 'package:expiro/core/di/firebase_runtime_provider.dart';
import 'package:expiro/core/firebase/fake_firebase_bootstrap.dart';
import 'package:expiro/core/firebase/firebase_bootstrap.dart';
import 'package:expiro/core/firebase/firebase_core_bootstrap.dart';
import 'package:expiro/core/firebase/firebase_runtime_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts the application with a safe local fallback when Firebase is not configured.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppEnvironment configuredEnvironment = AppEnvironment.fromDartDefines();
  final FirebaseBootstrap bootstrap = configuredEnvironment.enableFirebase
      ? FirebaseCoreBootstrap()
      : const FakeFirebaseBootstrap();
  final bool firebaseReady = (await bootstrap.initialize()).fold(
    onSuccess: (void _) => true,
    onFailure: (_) => false,
  );
  final bool firebaseInitialized =
      configuredEnvironment.enableFirebase && firebaseReady;
  final AppEnvironment runtimeEnvironment = AppEnvironment(
    flavor: configuredEnvironment.flavor,
    apiBaseUrl: configuredEnvironment.apiBaseUrl,
    enableNetworkLogging: configuredEnvironment.enableNetworkLogging,
    enableFirebase: firebaseInitialized,
  );

  runApp(
    ProviderScope(
      overrides: <Override>[
        appEnvironmentProvider.overrideWithValue(runtimeEnvironment),
        firebaseRuntimeStateProvider.overrideWithValue(
          FirebaseRuntimeState(
            enabledByConfiguration: configuredEnvironment.enableFirebase,
            initialized: firebaseInitialized,
          ),
        ),
      ],
      child: const ExpiroApp(),
    ),
  );
}
