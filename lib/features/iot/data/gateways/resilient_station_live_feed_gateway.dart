import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_live_feed_gateway.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';

/// Falls back to a named development fake when an unpaired local station backend is unreachable.
final class ResilientStationLiveFeedGateway implements StationLiveFeedGateway {
  /// Creates a gateway with an explicit real primary and safe local demonstration fallback.
  ResilientStationLiveFeedGateway({
    required StationLiveFeedGateway primary,
    required StationLiveFeedGateway fallback,
  }) : _primary = primary,
       _fallback = fallback;

  final StationLiveFeedGateway _primary;
  final StationLiveFeedGateway _fallback;

  @override
  Future<Result<StationLiveSnapshot, NetworkFailure>> fetchSnapshot(
    ScanStation station,
  ) async {
    final Result<StationLiveSnapshot, NetworkFailure> primary = await _primary
        .fetchSnapshot(station);
    return primary.fold<Future<Result<StationLiveSnapshot, NetworkFailure>>>(
      onSuccess: (StationLiveSnapshot snapshot) async =>
          Success<StationLiveSnapshot, NetworkFailure>(snapshot),
      onFailure: (NetworkFailure _) => _fallback.fetchSnapshot(station),
    );
  }
}
