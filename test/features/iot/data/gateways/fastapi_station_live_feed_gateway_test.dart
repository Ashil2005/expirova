import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/data/gateways/fastapi_station_live_feed_gateway.dart';
import 'package:expiro/features/iot/domain/scan_station.dart';
import 'package:expiro/features/iot/domain/station_live_snapshot.dart';
import 'package:expiro/features/iot/domain/station_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient apiClient;
  late FastApiStationLiveFeedGateway gateway;

  setUpAll(() {
    registerFallbackValue(const ApiRequest(method: 'GET', path: '/fallback'));
  });

  setUp(() {
    apiClient = _MockApiClient();
    gateway = FastApiStationLiveFeedGateway(apiClient);
  });

  test(
    'maps station and batch payloads from the documented snapshot endpoint',
    () async {
      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const Success<ApiResponse, NetworkFailure>(
          ApiResponse(
            statusCode: 200,
            data: <String, Object?>{
              'station': <String, Object?>{
                'status': 'capturing',
                'mac_address': '24:6F:28:AB:CD:01',
                'last_seen_at': '2026-07-31T10:00:00Z',
              },
              'results': <Object?>[
                <String, Object?>{
                  'id': 'result-1',
                  'barcode': '8901234567890',
                  'product_name': 'Cereal',
                  'expiry_at': '2027-08-31T00:00:00Z',
                  'confidence': 0.88,
                  'received_at': '2026-07-31T10:00:00Z',
                },
              ],
            },
            headers: <String, List<String>>{},
          ),
        ),
      );

      final result = await gateway.fetchSnapshot(_station());

      expect(
        result.fold(
          onSuccess: (StationLiveSnapshot value) => value.station.status,
          onFailure: (_) => null,
        ),
        StationStatus.capturing,
      );
      expect(
        result.fold(
          onSuccess: (StationLiveSnapshot value) =>
              value.results.single.productName,
          onFailure: (_) => '',
        ),
        'Cereal',
      );
    },
  );

  test(
    'rejects malformed or unavailable station responses with typed failures',
    () async {
      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const Success<ApiResponse, NetworkFailure>(
          ApiResponse(
            statusCode: 200,
            data: <String, Object?>{
              'station': <String, Object?>{'status': 17},
            },
            headers: <String, List<String>>{},
          ),
        ),
      );
      final invalid = await gateway.fetchSnapshot(_station());
      expect(
        invalid.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'station_snapshot_invalid',
      );

      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const FailureResult<ApiResponse, NetworkFailure>(
          NetworkFailure(message: 'Offline', code: 'offline'),
        ),
      );
      final unavailable = await gateway.fetchSnapshot(_station());
      expect(
        unavailable.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'offline',
      );
    },
  );
}

ScanStation _station() {
  return ScanStation(
    id: 'station-1',
    displayName: 'Counter station',
    endpoint: Uri.parse('https://api.example.org'),
    status: StationStatus.idle,
    pairedAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
