import 'dart:async';

import 'package:expiro/core/network/network_connectivity.dart';

/// Provides controllable connectivity for development, demos, and deterministic tests.
final class FakeNetworkConnectivity implements NetworkConnectivity {
  /// Starts the fake in a known network state.
  FakeNetworkConnectivity({bool initiallyOnline = true})
    : _isOnline = initiallyOnline;

  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  bool _isOnline;

  @override
  Future<bool> get isOnline async => _isOnline;

  @override
  Stream<bool> get onStatusChange => _changes.stream;

  /// Changes the reported connectivity and notifies listeners when it differs.
  void setOnline(bool value) {
    if (_isOnline == value) {
      return;
    }
    _isOnline = value;
    _changes.add(value);
  }

  /// Closes resources owned by this fake after a test or demo session.
  Future<void> dispose() => _changes.close();
}
