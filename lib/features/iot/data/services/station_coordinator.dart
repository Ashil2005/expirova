import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/scan_station_repository.dart';
import 'package:expiro/features/iot/domain/station_live_feed_gateway.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';
import 'package:expiro/features/iot/domain/station_status.dart';

/// Coordinates station pairing and snapshot persistence so operators keep offline visibility.
final class StationCoordinator {
  /// Creates a coordinator around repository and live-feed boundaries.
  StationCoordinator({
    required ScanStationRepository repository,
    required StationLiveFeedGateway liveFeedGateway,
  }) : _repository = repository,
       _liveFeedGateway = liveFeedGateway;

  final ScanStationRepository _repository;
  final StationLiveFeedGateway _liveFeedGateway;

  /// Saves a newly paired station before any network state is requested.
  Future<Result<ScanStation, StorageFailure>> pair({
    required String displayName,
    required Uri endpoint,
    required DateTime now,
    String? macAddress,
  }) async {
    final DateTime timestamp = now.toUtc();
    final ScanStation station = ScanStation(
      id: 'station-${timestamp.microsecondsSinceEpoch}',
      displayName: displayName.trim(),
      endpoint: endpoint,
      macAddress: macAddress,
      status: StationStatus.offline,
      pairedAt: timestamp,
      updatedAt: timestamp,
    );
    final Result<void, StorageFailure> saved = await _repository.saveStation(
      station,
    );
    return saved.fold(
      onSuccess: (void _) => Success<ScanStation, StorageFailure>(station),
      onFailure: (StorageFailure failure) =>
          FailureResult<ScanStation, StorageFailure>(failure),
    );
  }

  /// Persists a newest station snapshot and any received batch results before returning it.
  Future<Result<StationLiveSnapshot, Failure>> refresh(
    ScanStation station,
  ) async {
    final Result<StationLiveSnapshot, NetworkFailure> remote =
        await _liveFeedGateway.fetchSnapshot(station);
    return await remote.fold(
      onSuccess: (StationLiveSnapshot snapshot) async {
        final Result<void, StorageFailure> stationSaved = await _repository
            .saveStation(snapshot.station);
        final StorageFailure? stationFailure = stationSaved.fold(
          onSuccess: (void _) => null,
          onFailure: (StorageFailure failure) => failure,
        );
        if (stationFailure != null) {
          return FailureResult<StationLiveSnapshot, Failure>(stationFailure);
        }
        final Result<void, StorageFailure> resultsSaved = await _repository
            .saveBatchResults(snapshot.results);
        return resultsSaved.fold(
          onSuccess: (void _) =>
              Success<StationLiveSnapshot, Failure>(snapshot),
          onFailure: (StorageFailure failure) =>
              FailureResult<StationLiveSnapshot, Failure>(failure),
        );
      },
      onFailure: (NetworkFailure failure) =>
          FailureResult<StationLiveSnapshot, Failure>(failure),
    );
  }
}
