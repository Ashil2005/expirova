import 'package:expiro/core/firebase/firebase_runtime_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies startup Firebase state so diagnostics never infer initialization from configuration.
final Provider<FirebaseRuntimeState> firebaseRuntimeStateProvider =
    Provider<FirebaseRuntimeState>((Ref ref) {
      return const FirebaseRuntimeState(
        enabledByConfiguration: false,
        initialized: false,
      );
    });
