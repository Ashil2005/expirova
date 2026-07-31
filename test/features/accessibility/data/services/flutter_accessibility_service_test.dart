import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/accessibility/data/services/flutter_accessibility_service.dart';
import 'package:expiro/features/accessibility/domain/accessibility_announcement.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mocktail/mocktail.dart';

final class _MockFlutterTts extends Mock implements FlutterTts {}

void main() {
  late _MockFlutterTts textToSpeech;
  late FlutterAccessibilityService service;

  setUp(() {
    textToSpeech = _MockFlutterTts();
    service = FlutterAccessibilityService(textToSpeech);
  });

  test('speaks an enabled announcement in the configured language', () async {
    when(() => textToSpeech.setLanguage('en-US')).thenAnswer((_) async => 1);
    when(
      () => textToSpeech.speak('Expiry date confirmed.'),
    ).thenAnswer((_) async => 1);

    final Result<void, UnexpectedFailure> result = await service.announce(
      announcement: const AccessibilityAnnouncement(
        message: 'Expiry date confirmed.',
        isSuccess: true,
      ),
      textToSpeechEnabled: true,
      hapticFeedbackEnabled: false,
    );

    expect(
      result.fold(onSuccess: (_) => true, onFailure: (_) => false),
      isTrue,
    );
    verify(() => textToSpeech.setLanguage('en-US')).called(1);
    verify(() => textToSpeech.speak('Expiry date confirmed.')).called(1);
  });

  test('returns a typed failure when the platform TTS call fails', () async {
    when(
      () => textToSpeech.setLanguage('en-US'),
    ).thenThrow(StateError('no text-to-speech engine'));

    final Result<void, UnexpectedFailure> result = await service.announce(
      announcement: const AccessibilityAnnouncement(
        message: 'Expiry date confirmed.',
        isSuccess: false,
      ),
      textToSpeechEnabled: true,
      hapticFeedbackEnabled: false,
    );

    expect(
      result.fold(
        onSuccess: (_) => '',
        onFailure: (UnexpectedFailure failure) => failure.code,
      ),
      'accessibility_feedback_failed',
    );
    verifyNever(() => textToSpeech.speak(any()));
  });
}
