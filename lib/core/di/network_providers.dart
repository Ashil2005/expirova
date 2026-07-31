import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:expiro/core/config/app_environment.dart';
import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/di/app_environment_provider.dart';
import 'package:expiro/core/network/access_token_store.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/connectivity_plus_network_connectivity.dart';
import 'package:expiro/core/network/debug_network_log_sink.dart';
import 'package:expiro/core/network/dio_api_client.dart';
import 'package:expiro/core/network/drift_offline_operation_store.dart';
import 'package:expiro/core/network/network_connectivity.dart';
import 'package:expiro/core/network/offline_operation_store.dart';
import 'package:expiro/core/network/offline_queue_processor.dart';
import 'package:expiro/core/network/secure_access_token_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Supplies platform reachability through a replaceable abstraction for routing policy tests.
final Provider<NetworkConnectivity> networkConnectivityProvider =
    Provider<NetworkConnectivity>((Ref ref) {
      return ConnectivityPlusNetworkConnectivity(Connectivity());
    });

/// Supplies protected credential storage without exposing plugin usage to features.
final Provider<AccessTokenStore> accessTokenStoreProvider =
    Provider<AccessTokenStore>((Ref ref) {
      return SecureAccessTokenStore(const FlutterSecureStorage());
    });

/// Supplies the durable deferred-operation store after local schema initialization.
final FutureProvider<OfflineOperationStore> offlineOperationStoreProvider =
    FutureProvider<OfflineOperationStore>((Ref ref) async {
      final database = await ref.watch(appDatabaseProvider.future);
      return DriftOfflineOperationStore(database);
    });

/// Supplies the typed Dio boundary configured from the active flavor's base URL.
final FutureProvider<ApiClient> apiClientProvider = FutureProvider<ApiClient>((
  Ref ref,
) async {
  final AppEnvironment environment = ref.watch(appEnvironmentProvider);
  final OfflineOperationStore operationStore = await ref.watch(
    offlineOperationStoreProvider.future,
  );
  return DioApiClient.create(
    baseUri: environment.apiBaseUrl,
    tokenStore: ref.watch(accessTokenStoreProvider),
    connectivity: ref.watch(networkConnectivityProvider),
    operationStore: operationStore,
    enableLogging: environment.enableNetworkLogging,
    logSink: const DebugNetworkLogSink(),
  );
});

/// Supplies queue replay orchestration without coupling UI to network implementation details.
final FutureProvider<OfflineQueueProcessor> offlineQueueProcessorProvider =
    FutureProvider<OfflineQueueProcessor>((Ref ref) async {
      return OfflineQueueProcessor(
        apiClient: await ref.watch(apiClientProvider.future),
        operationStore: await ref.watch(offlineOperationStoreProvider.future),
      );
    });
