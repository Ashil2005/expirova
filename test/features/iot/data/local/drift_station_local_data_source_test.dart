import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/iot/data/local/drift_station_local_data_source.dart';
import 'package:expiro/features/iot/data/repositories/drift_scan_station_repository.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/domain/station_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftStationLocalDataSource source;
  late DriftScanStationRepository repository;

  setUp(() async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await database.initialize();
    source = DriftStationLocalDataSource(database);
    repository = DriftScanStationRepository(source);
  });

  tearDown(() => database.dispose());

  test(
    'persists station metadata and result batches with reactive streams',
    () async {
      final ScanStation station = _station();
      final StationBatchResult result = _result();
      final StreamIterator<List<ScanStation>> stations = StreamIterator(
        source.watchStations(),
      );
      expect(await stations.moveNext(), isTrue);
      expect(stations.current, isEmpty);

      final Future<bool> changed = stations.moveNext();
      await Future<void>.delayed(Duration.zero);
      await source.upsertStation(station);

      expect(await changed, isTrue);
      expect(
        (await source.fetchStations()).single.macAddress,
        '24:6F:28:AB:CD:01',
      );

      final StreamIterator<List<StationBatchResult>> results = StreamIterator(
        source.watchResults(station.id),
      );
      expect(await results.moveNext(), isTrue);
      final Future<bool> resultChanged = results.moveNext();
      await Future<void>.delayed(Duration.zero);
      await source.upsertResults(<StationBatchResult>[result]);

      expect(await resultChanged, isTrue);
      expect(
        (await source.fetchResults(station.id)).single.productName,
        'Cereal',
      );
      await stations.cancel();
      await results.cancel();
    },
  );

  test(
    'exposes station source operations through the repository contract',
    () async {
      expect(
        (await repository.saveStation(
          _station(),
        )).fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(
        (await repository.saveBatchResults(<StationBatchResult>[
          _result(),
        ])).fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(
        (await repository.watchStations().first).fold(
          onSuccess: (_) => true,
          onFailure: (_) => false,
        ),
        isTrue,
      );
      expect(
        (await repository.watchResults('station-1').first).fold(
          onSuccess: (_) => true,
          onFailure: (_) => false,
        ),
        isTrue,
      );
    },
  );
}

ScanStation _station() {
  return ScanStation(
    id: 'station-1',
    displayName: 'Counter station',
    endpoint: Uri.parse('http://10.0.2.2:8000'),
    macAddress: '24:6F:28:AB:CD:01',
    status: StationStatus.idle,
    lastSeenAt: DateTime.utc(2026, 7, 31, 10),
    pairedAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31, 10),
  );
}

StationBatchResult _result() {
  return StationBatchResult(
    id: 'result-1',
    stationId: 'station-1',
    barcode: '8901234567890',
    productName: 'Cereal',
    expiryDate: DateTime.utc(2027, 8, 31),
    confidence: 0.88,
    receivedAt: DateTime.utc(2026, 7, 31, 10),
  );
}
