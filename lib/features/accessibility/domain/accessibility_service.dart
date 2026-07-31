import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'accessibility_announcement.dart';

/// Provides spoken and haptic scan feedback without coupling feature code to Flutter plugins.
abstract interface class AccessibilityService {
  /// Announces a scan result using only the enabled assistive channels.
  Future<Result<void, UnexpectedFailure>> announce({
    required AccessibilityAnnouncement announcement,
    required bool textToSpeechEnabled,
    required bool hapticFeedbackEnabled,
  });
}
