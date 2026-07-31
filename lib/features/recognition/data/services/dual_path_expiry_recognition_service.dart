import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/network_connectivity.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/gateways/on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/domain/expiry_recognition_service.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_route.dart';
import 'package:expiro/features/recognition/domain/recognition_strategy.dart';

/// Orchestrates private ML Kit and cloud recovery through one confidence-aware service.
final class DualPathExpiryRecognitionService
    implements ExpiryRecognitionService {
  /// Creates the service with replaceable gateways and deterministic strategy policy.
  DualPathExpiryRecognitionService({
    required OnDeviceRecognitionGateway onDeviceGateway,
    required CloudRecognitionGateway cloudGateway,
    required NetworkConnectivity connectivity,
    RecognitionStrategy strategy = const RecognitionStrategy(),
  }) : _onDeviceGateway = onDeviceGateway,
       _cloudGateway = cloudGateway,
       _connectivity = connectivity,
       _strategy = strategy;

  final OnDeviceRecognitionGateway _onDeviceGateway;
  final CloudRecognitionGateway _cloudGateway;
  final NetworkConnectivity _connectivity;
  final RecognitionStrategy _strategy;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    final bool isOnline = await _isOnline();
    final decision = _strategy.decideInitial(input: input, isOnline: isOnline);
    if (decision.route == RecognitionRoute.cloud) {
      return _cloudFirstWithLocalFallback(input);
    }

    final Result<RecognitionResult, RecognitionFailure> local =
        await _onDeviceGateway.recognize(input);
    return local.fold(
      onSuccess: (RecognitionResult result) async {
        if (!_strategy.shouldEscalate(
          input: input,
          onDeviceResult: result,
          isOnline: isOnline,
        )) {
          return Success<RecognitionResult, RecognitionFailure>(result);
        }
        final Result<RecognitionResult, RecognitionFailure> cloud =
            await _cloudGateway.recognize(input);
        return cloud.fold(
          onSuccess: (RecognitionResult enhanced) =>
              Success<RecognitionResult, RecognitionFailure>(enhanced),
          onFailure: (RecognitionFailure _) =>
              Success<RecognitionResult, RecognitionFailure>(result),
        );
      },
      onFailure: (RecognitionFailure localFailure) async {
        if (!isOnline || !input.preferences.allowCloudProcessing) {
          return FailureResult<RecognitionResult, RecognitionFailure>(
            localFailure,
          );
        }
        return _cloudGateway.recognize(input);
      },
    );
  }

  Future<Result<RecognitionResult, RecognitionFailure>>
  _cloudFirstWithLocalFallback(RecognitionInput input) async {
    final Result<RecognitionResult, RecognitionFailure> cloud =
        await _cloudGateway.recognize(input);
    return cloud.fold(
      onSuccess: (RecognitionResult result) =>
          Success<RecognitionResult, RecognitionFailure>(result),
      onFailure: (RecognitionFailure _) => _onDeviceGateway.recognize(input),
    );
  }

  Future<bool> _isOnline() async {
    try {
      return await _connectivity.isOnline;
    } on Object {
      return false;
    }
  }
}
