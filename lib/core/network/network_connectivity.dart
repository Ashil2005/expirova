/// Abstracts connection reachability so routing policies remain deterministic in tests.
abstract interface class NetworkConnectivity {
  /// Returns the latest transport reachability observation.
  Future<bool> get isOnline;

  /// Emits only when observed connectivity changes between online and offline.
  Stream<bool> get onStatusChange;
}
