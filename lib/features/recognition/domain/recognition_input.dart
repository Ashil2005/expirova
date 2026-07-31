import 'packaging_template.dart';
import 'recognition_preferences.dart';
import 'scan_frame.dart';

/// Bundles a multi-frame capture and barcode context into one recognition operation.
final class RecognitionInput {
  /// Creates immutable input so both local and cloud paths evaluate identical evidence.
  RecognitionInput({
    required List<ScanFrame> frames,
    required this.preferences,
    this.barcode,
    this.packagingTemplate,
  }) : frames = List<ScanFrame>.unmodifiable(frames);

  /// Stores the burst of five to ten frames selected by the capture controller.
  final List<ScanFrame> frames;

  /// Stores explicit user consent and thresholds used by routing policy.
  final RecognitionPreferences preferences;

  /// Carries a barcode obtained from live scanning before OCR begins.
  final String? barcode;

  /// Carries product-specific expected formats and label guidance when available.
  final PackagingTemplate? packagingTemplate;

  /// Summarizes burst quality so routing can escalate degraded evidence deterministically.
  double get averageQuality {
    if (frames.isEmpty) {
      return 0.0;
    }
    final double total = frames.fold<double>(
      0.0,
      (double sum, ScanFrame frame) => sum + frame.qualityScore,
    );
    return total / frames.length;
  }
}
