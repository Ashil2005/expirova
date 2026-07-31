import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'recognition_input.dart';
import 'recognition_result.dart';

/// Defines one unified expiry-recognition operation independent of model location.
abstract interface class ExpiryRecognitionService {
  /// Recognizes expiry evidence from a multi-frame input without throwing across layers.
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  );
}
