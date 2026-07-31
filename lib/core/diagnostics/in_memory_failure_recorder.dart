import 'dart:async';

import 'package:expiro/core/diagnostics/failure_recorder.dart';
import 'package:expiro/core/errors/failure.dart';

/// Keeps the newest safe failure in memory because device diagnostics need no durable telemetry.
final class InMemoryFailureRecorder implements FailureRecorder {
  final StreamController<Failure?> _changes =
      StreamController<Failure?>.broadcast();
  Failure? _lastFailure;

  @override
  Stream<Failure?> get changes => _changes.stream;

  @override
  Failure? get lastFailure => _lastFailure;

  @override
  Future<void> dispose() => _changes.close();

  @override
  void record(Failure failure) {
    _lastFailure = failure;
    _changes.add(failure);
  }
}
