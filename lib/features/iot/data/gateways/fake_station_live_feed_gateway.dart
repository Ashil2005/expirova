import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/domain/station_live_feed_gateway.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';
import 'package:expiro/features/iot/domain/station_status.dart';

/// Supplies realistic station snapshots while physical ESP32 hardware is unavailable to a developer.
final class FakeStationLiveFeedGateway implements StationLiveFeedGateway {
  /// Creates deterministic dynamic-looking station status for local demonstrations and tests.
  const FakeStationLiveFeedGateway();

  @override
  Future<Result<StationLiveSnapshot, NetworkFailure>> fetchSnapshot(
    ScanStation station,
  ) async {
    final DateTime now = DateTime.now().toUtc();
    final bool capturing = now.second.isEven;
    final ScanStation updated = station.copyWith(
      status: capturing ? StationStatus.capturing : StationStatus.idle,
      lastSeenAt: now,
      updatedAt: now,
    );
    final List<StationBatchResult> results = capturing
        ? <StationBatchResult>[
            StationBatchResult(
              id: 'fake-result-${station.id}-${now.minute}',
              stationId: station.id,
              barcode: '8901234567890',
              productName: 'Demo oral rehydration salts',
              expiryDate: DateTime.utc(now.year + 1, 8, 31),
              confidence: 0.88,
              receivedAt: now,
            ),
          ]
        : const <StationBatchResult>[];
    return Success<StationLiveSnapshot, NetworkFailure>(
      StationLiveSnapshot(station: updated, results: results),
    );
  }
}
