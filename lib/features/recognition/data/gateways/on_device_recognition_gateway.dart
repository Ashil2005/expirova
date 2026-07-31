import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';

/// Defines the local mobile recognition adapter without exposing ML Kit to routing policy.
abstract interface class OnDeviceRecognitionGateway {
  /// Produces locally recognized and validated expiry evidence for a burst of frames.
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  );
}
