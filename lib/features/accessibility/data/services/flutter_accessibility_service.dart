import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/accessibility/domain/accessibility_announcement.dart';
import 'package:expiro/features/accessibility/domain/accessibility_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Uses platform TTS and tactile feedback while keeping plugin calls out of feature UI.
final class FlutterAccessibilityService implements AccessibilityService {
  /// Creates an accessibility adapter around a mockable Flutter TTS instance.
  FlutterAccessibilityService(this._textToSpeech);

  final FlutterTts _textToSpeech;

  @override
  Future<Result<void, UnexpectedFailure>> announce({
    required AccessibilityAnnouncement announcement,
    required bool textToSpeechEnabled,
    required bool hapticFeedbackEnabled,
  }) async {
    try {
      if (textToSpeechEnabled) {
        await _textToSpeech.setLanguage('en-US');
        await _textToSpeech.speak(announcement.message);
      }
      if (hapticFeedbackEnabled && announcement.isSuccess) {
        await HapticFeedback.mediumImpact();
      }
      return const Success<void, UnexpectedFailure>(null);
    } on Object {
      return const FailureResult<void, UnexpectedFailure>(
        UnexpectedFailure(
          message: 'Assistive feedback is unavailable on this device.',
          code: 'accessibility_feedback_failed',
        ),
      );
    }
  }
}
