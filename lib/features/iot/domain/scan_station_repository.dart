import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'scan_station.dart';
import 'station_batch_result.dart';

/// Declares offline-first paired-station persistence without exposing SQLite implementation details.
abstract interface class ScanStationRepository {
  /// Watches paired stations and status changes for the operations screen.
  Stream<Result<List<ScanStation>, StorageFailure>> watchStations();

  /// Watches recent batch results for one selected station.
  Stream<Result<List<StationBatchResult>, StorageFailure>> watchResults(
    String stationId,
  );

  /// Saves pairing details or a fresh status snapshot before further UI work.
  Future<Result<void, StorageFailure>> saveStation(ScanStation station);

  /// Saves every received batch result so it remains visible offline.
  Future<Result<void, StorageFailure>> saveBatchResults(
    List<StationBatchResult> results,
  );
}
