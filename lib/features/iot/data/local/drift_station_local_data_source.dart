import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/domain/station_status.dart';

/// Maps paired station metadata and batch results to local rows without leaking maps upward.
final class DriftStationLocalDataSource {
  /// Creates a station source around the shared locally authoritative database.
  DriftStationLocalDataSource(this._database);

  final AppDatabase _database;

  /// Watches paired station metadata whenever pairing or status changes occur.
  Stream<List<ScanStation>> watchStations() async* {
    yield await fetchStations();
    await for (final void _ in _database.stationChanges) {
      yield await fetchStations();
    }
  }

  /// Watches recent results for one station after status or batch updates occur.
  Stream<List<StationBatchResult>> watchResults(String stationId) async* {
    yield await fetchResults(stationId);
    await for (final void _ in _database.stationChanges) {
      yield await fetchResults(stationId);
    }
  }

  /// Reads paired stations in most-recently-updated order.
  Future<List<ScanStation>> fetchStations() async {
    final List<Map<String, Object?>> rows = await _database.readStationRows();
    return rows.map(_stationFromRow).toList(growable: false);
  }

  /// Reads the station's recent batch recovery results.
  Future<List<StationBatchResult>> fetchResults(String stationId) async {
    final List<Map<String, Object?>> rows = await _database
        .readStationResultRows(stationId);
    return rows.map(_resultFromRow).toList(growable: false);
  }

  /// Persists a pairing record or remote station state update.
  Future<void> upsertStation(ScanStation station) {
    return _database.upsertStationRow(<String, Object?>{
      'id': station.id,
      'display_name': station.displayName,
      'endpoint': station.endpoint.toString(),
      'mac_address': station.macAddress,
      'status': station.status.storageValue,
      'last_seen_at': station.lastSeenAt?.millisecondsSinceEpoch,
      'paired_at': station.pairedAt.millisecondsSinceEpoch,
      'updated_at': station.updatedAt.millisecondsSinceEpoch,
    });
  }

  /// Persists a result batch before the operator promotes records into inventory.
  Future<void> upsertResults(List<StationBatchResult> results) async {
    for (final StationBatchResult result in results) {
      await _database.upsertStationResultRow(<String, Object?>{
        'id': result.id,
        'station_id': result.stationId,
        'barcode': result.barcode,
        'product_name': result.productName,
        'expiry_at': result.expiryDate?.millisecondsSinceEpoch,
        'confidence': result.confidence,
        'received_at': result.receivedAt.millisecondsSinceEpoch,
      });
    }
  }

  ScanStation _stationFromRow(Map<String, Object?> row) {
    return ScanStation(
      id: row['id']! as String,
      displayName: row['display_name']! as String,
      endpoint: Uri.parse(row['endpoint']! as String),
      macAddress: row['mac_address'] as String?,
      status: StationStatus.fromStorageValue(row['status']! as String),
      lastSeenAt: _dateOrNull(row['last_seen_at']),
      pairedAt: DateTime.fromMillisecondsSinceEpoch(
        row['paired_at']! as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row['updated_at']! as int,
        isUtc: true,
      ),
    );
  }

  StationBatchResult _resultFromRow(Map<String, Object?> row) {
    return StationBatchResult(
      id: row['id']! as String,
      stationId: row['station_id']! as String,
      barcode: row['barcode'] as String?,
      productName: row['product_name']! as String,
      expiryDate: _dateOrNull(row['expiry_at']),
      confidence: (row['confidence']! as num).toDouble(),
      receivedAt: DateTime.fromMillisecondsSinceEpoch(
        row['received_at']! as int,
        isUtc: true,
      ),
    );
  }

  DateTime? _dateOrNull(Object? value) {
    if (value is! int) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
}
