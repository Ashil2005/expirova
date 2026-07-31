import '../../validation/domain/date_validation_report.dart';
import '../../validation/domain/validation_disposition.dart';
import 'recognition_source.dart';

/// Carries recoverable expiry evidence from either recognition path into confirmation UI.
final class RecognitionResult {
  /// Creates a confidence-calibrated result with immutable source evidence.
  RecognitionResult({
    required this.rawText,
    required this.validation,
    required this.source,
    required double confidence,
    this.barcode,
    this.templateId,
    List<String> guidance = const <String>[],
  }) : confidence = confidence.clamp(0.0, 1.0).toDouble(),
       guidance = List<String>.unmodifiable(guidance);

  /// Stores the detected product barcode when a readable barcode was present.
  final String? barcode;

  /// Stores the raw fused OCR text so users can review an uncertain interpretation.
  final String rawText;

  /// Stores the pure-Dart validation report that drives acceptance or confirmation.
  final DateValidationReport validation;

  /// Identifies whether on-device, cloud, or a fake implementation produced the evidence.
  final RecognitionSource source;

  /// Stores a calibrated path-level score used by the dual-path escalation policy.
  final double confidence;

  /// Identifies the barcode-derived template used to constrain date interpretation.
  final String? templateId;

  /// Carries concise capture guidance that can be read aloud or displayed in the overlay.
  final List<String> guidance;

  /// Exposes the selected expiry date while preserving a rejected result as null.
  DateTime? get expiryDate => validation.primaryExpiry?.date;

  /// Signals that a user decision remains essential before an item is auto-saved.
  bool get requiresConfirmation =>
      validation.disposition != ValidationDisposition.accepted;
}
