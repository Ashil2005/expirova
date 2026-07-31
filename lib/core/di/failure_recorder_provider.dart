import 'dart:async';

import 'package:expiro/core/diagnostics/failure_recorder.dart';
import 'package:expiro/core/diagnostics/in_memory_failure_recorder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies a scope-owned failure ledger rather than a global error singleton.
final Provider<FailureRecorder> failureRecorderProvider =
    Provider<FailureRecorder>((Ref ref) {
      final InMemoryFailureRecorder recorder = InMemoryFailureRecorder();
      ref.onDispose(() {
        unawaited(recorder.dispose());
      });
      return recorder;
    });
