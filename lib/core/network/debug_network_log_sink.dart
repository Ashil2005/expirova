import 'package:expiro/core/network/network_log_sink.dart';
import 'package:flutter/foundation.dart';

/// Emits debug-only diagnostics while keeping production logging opt-in by configuration.
final class DebugNetworkLogSink implements NetworkLogSink {
  /// Creates a sink that delegates to Flutter's throttled diagnostic printer.
  const DebugNetworkLogSink();

  @override
  void log(String message) {
    debugPrint(message);
  }
}
