import 'package:expiro/core/config/firebase_runtime_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirebaseRuntimeOptions', () {
    test(
      'creates explicit Firebase options when required fields are present',
      () {
        const FirebaseRuntimeOptions runtimeOptions = FirebaseRuntimeOptions(
          apiKey: 'api-key',
          appId: 'app-id',
          messagingSenderId: 'sender-id',
          projectId: 'project-id',
          storageBucket: 'bucket.example',
        );

        final options = runtimeOptions.firebaseOptions;

        expect(runtimeOptions.isConfigured, isTrue);
        expect(options?.projectId, 'project-id');
        expect(options?.storageBucket, 'bucket.example');
      },
    );

    test('keeps incomplete values on configured native defaults', () {
      const FirebaseRuntimeOptions runtimeOptions = FirebaseRuntimeOptions(
        apiKey: '',
        appId: 'app-id',
        messagingSenderId: 'sender-id',
        projectId: 'project-id',
      );

      expect(runtimeOptions.isConfigured, isFalse);
      expect(runtimeOptions.firebaseOptions, isNull);
    });
  });
}
