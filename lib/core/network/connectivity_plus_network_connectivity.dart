import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:expiro/core/network/network_connectivity.dart';

/// Adapts platform connectivity signals without exposing plugin types upstream.
final class ConnectivityPlusNetworkConnectivity implements NetworkConnectivity {
  /// Creates the adapter with an injectable plugin for deterministic tests.
  ConnectivityPlusNetworkConnectivity(this._connectivity);

  final Connectivity _connectivity;

  @override
  Future<bool> get isOnline async {
    final List<ConnectivityResult> results = await _connectivity
        .checkConnectivity();
    return _hasNetwork(results);
  }

  @override
  Stream<bool> get onStatusChange {
    return _connectivity.onConnectivityChanged.map(_hasNetwork).distinct();
  }

  static bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((ConnectivityResult result) {
      return result != ConnectivityResult.none;
    });
  }
}
