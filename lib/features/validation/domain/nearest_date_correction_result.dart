import 'ocr_correction_proposal.dart';
import 'parsed_date_value.dart';

/// Combines a corrected parser value with the evidence required to review it.
final class NearestDateCorrectionResult {
  /// Creates a nearest plausible date correction.
  const NearestDateCorrectionResult({
    required this.value,
    required this.proposal,
  });

  /// Holds the calendar-plausible parsed value selected by edit distance.
  final ParsedDateValue value;

  /// Explains the minimal correction that produced the parsed value.
  final OcrCorrectionProposal proposal;
}
