/// Receives sanitized transport diagnostics without coupling clients to a logger package.
abstract interface class NetworkLogSink {
  /// Records a diagnostic message that is already safe for developer-facing output.
  void log(String message);
}
