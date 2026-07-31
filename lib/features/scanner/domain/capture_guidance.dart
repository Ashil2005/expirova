/// Identifies the one-handed capture instruction that should be presented to the user.
enum CaptureGuidance {
  /// Indicates that a multi-frame capture can begin.
  ready('Ready to capture'),

  /// Requests less device motion before taking the next burst frame.
  holdSteady('Hold steady'),

  /// Requests a closer or better-focused framing of the expiry label.
  moveCloser('Move closer'),

  /// Requests an angle change to reduce reflective packaging glare.
  glareDetected('Glare detected');

  /// Creates guidance with short text suitable for visual and spoken feedback.
  const CaptureGuidance(this.message);

  /// Stores the concise instruction rendered in the live camera overlay.
  final String message;
}
