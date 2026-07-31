import 'scan_station.dart';
import 'station_batch_result.dart';

/// Bundles one station status update and the batch results received with it.
final class StationLiveSnapshot {
  /// Creates immutable live data suitable for persistence before presentation updates.
  StationLiveSnapshot({
    required this.station,
    required List<StationBatchResult> results,
  }) : results = List<StationBatchResult>.unmodifiable(results);

  /// Supplies the freshest known station state.
  final ScanStation station;

  /// Supplies recent received batch results, which can be empty on a heartbeat.
  final List<StationBatchResult> results;
}
