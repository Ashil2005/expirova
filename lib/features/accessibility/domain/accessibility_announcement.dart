/// Describes a short, privacy-safe message that can be spoken after a scan result.
final class AccessibilityAnnouncement {
  /// Creates an immutable announcement that works across TTS and haptic adapters.
  const AccessibilityAnnouncement({
    required this.message,
    required this.isSuccess,
  });

  /// Stores the message suitable for a concise text-to-speech readout.
  final String message;

  /// Signals whether a positive haptic cue should accompany the announcement.
  final bool isSuccess;
}
