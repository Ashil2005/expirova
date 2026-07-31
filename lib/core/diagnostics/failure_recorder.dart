import 'package:expiro/core/errors/failure.dart';

/// Retains the newest typed failure so field diagnostics can report real runtime evidence.
abstract interface class FailureRecorder {
  /// Returns the latest failure recorded by a participating application boundary.
  Failure? get lastFailure;

  /// Emits the latest failure after each record operation for reactive diagnostic UI.
  Stream<Failure?> get changes;

  /// Records a safe typed failure without retaining stack traces or sensitive payloads.
  void record(Failure failure);

  /// Releases stream resources when the owning provider scope is disposed.
  Future<void> dispose();
}
