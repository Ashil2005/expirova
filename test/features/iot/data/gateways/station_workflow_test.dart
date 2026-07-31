import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/data/gateways/fake_station_live_feed_gateway.dart';
import 'package:expiro/features/iot/data/gateways/resilient_station_live_feed_gateway.dart';
import 'package:expiro/features/iot/data/services/station_coordinator.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/scan_station_repository.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/domain/station_live_feed_gateway.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';
import 'package:expiro/features/iot/domain/station_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'uses station fakes and falls back after a typed remote failure',
    () async {
      final ScanStation station = _station();
      final FakeStationLiveFeedGateway fake =
          const FakeStationLiveFeedGateway();
      final fakeResult = await fake.fetchSnapshot(station);
      expect(
        fakeResult.fold(
          onSuccess: (value) => value.station.id,
          onFailure: (_) => '',
        ),
        station.id,
      );

      final _Gateway primary = _Gateway(
        const FailureResult<StationLiveSnapshot, NetworkFailure>(
          NetworkFailure(message: 'Offline', code: 'offline'),
        ),
      );
      final _Gateway fallback = _Gateway(
        Success<StationLiveSnapshot, NetworkFailure>(_snapshot(station)),
      );
      final ResilientStationLiveFeedGateway resilient =
          ResilientStationLiveFeedGateway(primary: primary, fallback: fallback);

      final result = await resilient.fetchSnapshot(station);
      expect(
        result.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(primary.calls, 1);
      expect(fallback.calls, 1);
    },
  );

  test(
    'pairs and persists a successful station snapshot before returning it',
    () async {
      final _MemoryRepository repository = _MemoryRepository();
      final ScanStation station = _station();
      final StationCoordinator coordinator = StationCoordinator(
        repository: repository,
        liveFeedGateway: _Gateway(
          Success<StationLiveSnapshot, NetworkFailure>(_snapshot(station)),
        ),
      );

      final paired = await coordinator.pair(
        displayName: ' Counter ',
        endpoint: Uri.parse('https://api.example.org'),
        now: DateTime.utc(2026, 7, 31),
        macAddress: '24:6F:28:AB:CD:01',
      );
      final refreshed = await coordinator.refresh(station);

      expect(
        paired.fold(
          onSuccess: (value) => value.displayName,
          onFailure: (_) => '',
        ),
        'Counter',
      );
      expect(
        refreshed.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(repository.stations, hasLength(2));
      expect(repository.results.single.id, 'result-1');
    },
  );

  test('preserves a typed station network failure', () async {
    final StationCoordinator coordinator = StationCoordinator(
      repository: _MemoryRepository(),
      liveFeedGateway: _Gateway(
        const FailureResult<StationLiveSnapshot, NetworkFailure>(
          NetworkFailure(message: 'Offline', code: 'offline'),
        ),
      ),
    );

    final result = await coordinator.refresh(_station());

    expect(
      result.fold(onSuccess: (_) => '', onFailure: (failure) => failure.code),
      'offline',
    );
  });
}

final class _Gateway implements StationLiveFeedGateway {
  _Gateway(this._result);

  final Result<StationLiveSnapshot, NetworkFailure> _result;
  int calls = 0;

  @override
  Future<Result<StationLiveSnapshot, NetworkFailure>> fetchSnapshot(
    ScanStation station,
  ) async {
    calls += 1;
    return _result;
  }
}

final class _MemoryRepository implements ScanStationRepository {
  final List<ScanStation> stations = <ScanStation>[];
  final List<StationBatchResult> results = <StationBatchResult>[];

  @override
  Future<Result<void, StorageFailure>> saveBatchResults(
    List<StationBatchResult> values,
  ) async {
    results.addAll(values);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Future<Result<void, StorageFailure>> saveStation(ScanStation station) async {
    stations.add(station);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Stream<Result<List<StationBatchResult>, StorageFailure>> watchResults(
    String stationId,
  ) {
    return Stream<Result<List<StationBatchResult>, StorageFailure>>.value(
      Success<List<StationBatchResult>, StorageFailure>(results),
    );
  }

  @override
  Stream<Result<List<ScanStation>, StorageFailure>> watchStations() {
    return Stream<Result<List<ScanStation>, StorageFailure>>.value(
      Success<List<ScanStation>, StorageFailure>(stations),
    );
  }
}

ScanStation _station() {
  return ScanStation(
    id: 'station-1',
    displayName: 'Counter',
    endpoint: Uri.parse('https://api.example.org'),
    status: StationStatus.idle,
    pairedAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}

StationLiveSnapshot _snapshot(ScanStation station) {
  return StationLiveSnapshot(
    station: station.copyWith(status: StationStatus.capturing),
    results: <StationBatchResult>[
      StationBatchResult(
        id: 'result-1',
        stationId: station.id,
        productName: 'Cereal',
        confidence: 0.88,
        receivedAt: DateTime.utc(2026, 7, 31),
      ),
    ],
  );
}
