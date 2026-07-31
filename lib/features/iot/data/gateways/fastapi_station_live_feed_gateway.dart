import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/domain/station_live_feed_gateway.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';
import 'package:expiro/features/iot/domain/station_status.dart';

/// Reads fixed-station status and recent batch results from the FastAPI contract.
final class FastApiStationLiveFeedGateway implements StationLiveFeedGateway {
  /// Creates a gateway around the shared retrying API client.
  FastApiStationLiveFeedGateway(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Result<StationLiveSnapshot, NetworkFailure>> fetchSnapshot(
    ScanStation station,
  ) async {
    final Result<ApiResponse, NetworkFailure> response = await _apiClient.send(
      ApiRequest(method: 'GET', path: '/v1/stations/${station.id}/snapshot'),
    );
    return response.fold(
      onSuccess: (ApiResponse value) {
        final Map<String, Object?>? payload = _map(value.data);
        if (value.statusCode < 200 ||
            value.statusCode >= 300 ||
            payload == null) {
          return FailureResult<StationLiveSnapshot, NetworkFailure>(
            NetworkFailure(
              message: 'Station status is unavailable right now.',
              code: 'station_snapshot_rejected',
              isRetryable: value.statusCode >= 500,
            ),
          );
        }
        try {
          return Success<StationLiveSnapshot, NetworkFailure>(
            StationLiveSnapshot(
              station: _stationFromPayload(payload, station),
              results: _resultsFromPayload(payload, station.id),
            ),
          );
        } on Object {
          return const FailureResult<StationLiveSnapshot, NetworkFailure>(
            NetworkFailure(
              message: 'Station status had an unexpected response shape.',
              code: 'station_snapshot_invalid',
            ),
          );
        }
      },
      onFailure: (NetworkFailure failure) =>
          FailureResult<StationLiveSnapshot, NetworkFailure>(failure),
    );
  }

  ScanStation _stationFromPayload(
    Map<String, Object?> payload,
    ScanStation fallback,
  ) {
    final Map<String, Object?> station = _map(payload['station']) ?? payload;
    final String status =
        station['status'] as String? ?? fallback.status.storageValue;
    return fallback.copyWith(
      status: StationStatus.fromStorageValue(status),
      macAddress: station['mac_address'] as String? ?? fallback.macAddress,
      lastSeenAt: _date(station['last_seen_at']) ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  List<StationBatchResult> _resultsFromPayload(
    Map<String, Object?> payload,
    String stationId,
  ) {
    final Object? candidate = payload['results'];
    if (candidate is! List<Object?>) {
      return const <StationBatchResult>[];
    }
    return candidate
        .map(_map)
        .whereType<Map<String, Object?>>()
        .map(
          (Map<String, Object?> value) => StationBatchResult(
            id:
                value['id'] as String? ??
                'station-result-${DateTime.now().microsecondsSinceEpoch}',
            stationId: stationId,
            barcode: value['barcode'] as String?,
            productName:
                value['product_name'] as String? ?? 'Unlabelled product',
            expiryDate: _date(value['expiry_at']),
            confidence: (value['confidence'] as num?)?.toDouble() ?? 0.0,
            receivedAt: _date(value['received_at']) ?? DateTime.now(),
          ),
        )
        .toList(growable: false);
  }

  Map<String, Object?>? _map(Object? value) {
    if (value is! Map<Object?, Object?>) {
      return null;
    }
    return value.map<String, Object?>(
      (Object? key, Object? entry) =>
          MapEntry<String, Object?>(key.toString(), entry),
    );
  }

  DateTime? _date(Object? value) {
    if (value is! String) {
      return null;
    }
    return DateTime.tryParse(value);
  }
}
