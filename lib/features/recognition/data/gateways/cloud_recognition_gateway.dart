import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';

/// Defines the backend heavy recognition adapter without leaking transport details to policy.
abstract interface class CloudRecognitionGateway {
  /// Produces enhanced, region-targeted, and validated expiry evidence for a burst of frames.
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  );
}
