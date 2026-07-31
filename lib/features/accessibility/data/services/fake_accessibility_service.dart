import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/accessibility/domain/accessibility_announcement.dart';
import 'package:expiro/features/accessibility/domain/accessibility_service.dart';

/// Records announcements in memory for tests without requiring platform speech or haptic channels.
final class FakeAccessibilityService implements AccessibilityService {
  /// Creates an empty fake assistive-feedback adapter.
  FakeAccessibilityService();

  final List<AccessibilityAnnouncement> _announcements =
      <AccessibilityAnnouncement>[];

  /// Exposes immutable recorded announcements for focused behavior tests.
  List<AccessibilityAnnouncement> get announcements =>
      List<AccessibilityAnnouncement>.unmodifiable(_announcements);

  @override
  Future<Result<void, UnexpectedFailure>> announce({
    required AccessibilityAnnouncement announcement,
    required bool textToSpeechEnabled,
    required bool hapticFeedbackEnabled,
  }) async {
    if (textToSpeechEnabled || hapticFeedbackEnabled) {
      _announcements.add(announcement);
    }
    return const Success<void, UnexpectedFailure>(null);
  }
}
