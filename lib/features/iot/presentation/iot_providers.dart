import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/di/network_providers.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/data/gateways/fake_station_live_feed_gateway.dart';
import 'package:expiro/features/iot/data/gateways/fastapi_station_live_feed_gateway.dart';
import 'package:expiro/features/iot/data/gateways/resilient_station_live_feed_gateway.dart';
import 'package:expiro/features/iot/data/local/drift_station_local_data_source.dart';
import 'package:expiro/features/iot/data/repositories/drift_scan_station_repository.dart';
import 'package:expiro/features/iot/data/services/station_coordinator.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/scan_station_repository.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/domain/station_live_feed_gateway.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies locally authoritative paired-station storage after database initialization.
final FutureProvider<ScanStationRepository> scanStationRepositoryProvider =
    FutureProvider<ScanStationRepository>((Ref ref) async {
      return DriftScanStationRepository(
        DriftStationLocalDataSource(
          await ref.watch(appDatabaseProvider.future),
        ),
      );
    });

/// Supplies a FastAPI station feed with a clearly named fake fallback for hardware-free work.
final FutureProvider<StationLiveFeedGateway> stationLiveFeedGatewayProvider =
    FutureProvider<StationLiveFeedGateway>((Ref ref) async {
      final ApiClient apiClient = await ref.watch(apiClientProvider.future);
      return ResilientStationLiveFeedGateway(
        primary: FastApiStationLiveFeedGateway(apiClient),
        fallback: const FakeStationLiveFeedGateway(),
      );
    });

/// Coordinates pairing, refresh, and batch persistence through feature boundaries.
final FutureProvider<StationCoordinator> stationCoordinatorProvider =
    FutureProvider<StationCoordinator>((Ref ref) async {
      return StationCoordinator(
        repository: await ref.watch(scanStationRepositoryProvider.future),
        liveFeedGateway: await ref.watch(stationLiveFeedGatewayProvider.future),
      );
    });

/// Streams local paired station state without throwing into the operator interface.
final StreamProvider<Result<List<ScanStation>, StorageFailure>>
stationsProvider = StreamProvider<Result<List<ScanStation>, StorageFailure>>((
  Ref ref,
) async* {
  final ScanStationRepository repository = await ref.watch(
    scanStationRepositoryProvider.future,
  );
  yield* repository.watchStations();
});

/// Streams recent locally stored batch results for one station.
final StreamProviderFamily<
  Result<List<StationBatchResult>, StorageFailure>,
  String
>
stationBatchResultsProvider =
    StreamProvider.family<
      Result<List<StationBatchResult>, StorageFailure>,
      String
    >((Ref ref, String stationId) async* {
      final ScanStationRepository repository = await ref.watch(
        scanStationRepositoryProvider.future,
      );
      yield* repository.watchResults(stationId);
    });
