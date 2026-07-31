import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'scan_station.dart';
import 'station_live_snapshot.dart';

/// Reads a station health snapshot from an available station or backend feed.
abstract interface class StationLiveFeedGateway {
  /// Requests one current status and recent batch result payload for a paired station.
  Future<Result<StationLiveSnapshot, NetworkFailure>> fetchSnapshot(
    ScanStation station,
  );
}
