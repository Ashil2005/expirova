import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/data/local/drift_station_local_data_source.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/scan_station_repository.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';

/// Implements local paired-station storage while mapping data-source errors into typed results.
final class DriftScanStationRepository implements ScanStationRepository {
  /// Creates a repository with a replaceable local source for focused tests.
  DriftScanStationRepository(this._localDataSource);

  final DriftStationLocalDataSource _localDataSource;

  @override
  Future<Result<void, StorageFailure>> saveBatchResults(
    List<StationBatchResult> results,
  ) async {
    try {
      await _localDataSource.upsertResults(results);
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'Station batch results could not be saved.',
          code: 'station_results_save_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> saveStation(ScanStation station) async {
    try {
      await _localDataSource.upsertStation(station);
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'Station pairing data could not be saved.',
          code: 'station_save_failed',
        ),
      );
    }
  }

  @override
  Stream<Result<List<StationBatchResult>, StorageFailure>> watchResults(
    String stationId,
  ) async* {
    try {
      await for (final List<StationBatchResult> results
          in _localDataSource.watchResults(stationId)) {
        yield Success<List<StationBatchResult>, StorageFailure>(results);
      }
    } on Object {
      yield const FailureResult<List<StationBatchResult>, StorageFailure>(
        StorageFailure(
          message: 'Station batch results are temporarily unavailable.',
          code: 'station_results_watch_failed',
        ),
      );
    }
  }

  @override
  Stream<Result<List<ScanStation>, StorageFailure>> watchStations() async* {
    try {
      await for (final List<ScanStation> stations
          in _localDataSource.watchStations()) {
        yield Success<List<ScanStation>, StorageFailure>(stations);
      }
    } on Object {
      yield const FailureResult<List<ScanStation>, StorageFailure>(
        StorageFailure(
          message: 'Paired stations are temporarily unavailable.',
          code: 'station_watch_failed',
        ),
      );
    }
  }
}
