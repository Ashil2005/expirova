import 'dart:async';

import 'package:expiro/core/di/network_providers.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/features/recognition/data/gateways/cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/gateways/fake_packaging_template_repository.dart';
import 'package:expiro/features/recognition/data/gateways/fastapi_cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/gateways/google_mlkit_on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/gateways/on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/services/dual_path_expiry_recognition_service.dart';
import 'package:expiro/features/recognition/data/services/scanner_recognition_workflow.dart';
import 'package:expiro/features/recognition/domain/expiry_recognition_service.dart';
import 'package:expiro/features/recognition/domain/packaging_template_repository.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_strategy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Supplies the default consented routing preferences until the settings repository overrides them.
final Provider<RecognitionPreferences> recognitionPreferencesProvider =
    Provider<RecognitionPreferences>((Ref ref) {
      return RecognitionPreferences(
        mode: RecognitionMode.balanced,
        allowCloudProcessing: true,
        cloudEscalationThreshold: 0.78,
        confirmationThreshold: 0.8,
      );
    });

/// Supplies barcode-derived packaging context without coupling screens to catalog storage.
final Provider<PackagingTemplateRepository>
packagingTemplateRepositoryProvider = Provider<PackagingTemplateRepository>((
  Ref ref,
) {
  return const FakePackagingTemplateRepository();
});

/// Supplies native ML Kit for the on-device fast path and releases it with the provider scope.
final Provider<OnDeviceRecognitionGateway> onDeviceRecognitionGatewayProvider =
    Provider<OnDeviceRecognitionGateway>((Ref ref) {
      final GoogleMlKitOnDeviceRecognitionGateway gateway =
          GoogleMlKitOnDeviceRecognitionGateway(
            barcodeScanner: BarcodeScanner(),
            textRecognizer: TextRecognizer(script: TextRecognitionScript.latin),
          );
      ref.onDispose(() {
        unawaited(gateway.dispose());
      });
      return gateway;
    });

/// Supplies the FastAPI enhancement path behind the same recognition gateway contract.
final FutureProvider<CloudRecognitionGateway> cloudRecognitionGatewayProvider =
    FutureProvider<CloudRecognitionGateway>((Ref ref) async {
      final ApiClient apiClient = await ref.watch(apiClientProvider.future);
      return FastApiCloudRecognitionGateway(apiClient: apiClient);
    });

/// Supplies the one central dual-path interface that every scanner flow invokes.
final FutureProvider<ExpiryRecognitionService>
expiryRecognitionServiceProvider = FutureProvider<ExpiryRecognitionService>((
  Ref ref,
) async {
  return DualPathExpiryRecognitionService(
    onDeviceGateway: ref.watch(onDeviceRecognitionGatewayProvider),
    cloudGateway: await ref.watch(cloudRecognitionGatewayProvider.future),
    connectivity: ref.watch(networkConnectivityProvider),
    strategy: const RecognitionStrategy(),
  );
});

/// Supplies the barcode-template workflow used by the camera scanner screen.
final FutureProvider<ScannerRecognitionWorkflow>
scannerRecognitionWorkflowProvider = FutureProvider<ScannerRecognitionWorkflow>(
  (Ref ref) async {
    return ScannerRecognitionWorkflow(
      recognitionService: await ref.watch(
        expiryRecognitionServiceProvider.future,
      ),
      templateRepository: ref.watch(packagingTemplateRepositoryProvider),
    );
  },
);
