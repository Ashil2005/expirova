part of '../date_validation_engine.dart';

class _CandidateDraft {
  _CandidateDraft({
    required this.value,
    required this.sourceText,
    required this.normalizedText,
    required this.startIndex,
    required this.signal,
    required this.correction,
  }) : label = signal.label;

  final ParsedDateValue value;
  final String sourceText;
  final String normalizedText;
  final int startIndex;
  final DateLabelSignal signal;
  final OcrCorrectionProposal? correction;
  final List<ValidationIssue> issues = <ValidationIssue>[];
  DateLabelKind label;
  bool inferredLabel = false;
  bool chronologicalConflict = false;
}

class _BestBeforeRule {
  const _BestBeforeRule({
    required this.months,
    required this.startIndex,
    required this.sourceText,
  });

  final int months;
  final int startIndex;
  final String sourceText;

  static _BestBeforeRule? extract(String text) {
    final RegExpMatch? match = RegExp(
      r'\b(?:BEST\s*BEFORE|BBE?)\s*(\d{1,2})\s*MONTHS?\s*(?:FROM|AFTER)\s*(?:MFG|MFD|MANUFACTURED?|MANUFACTURE)\b',
      caseSensitive: false,
    ).firstMatch(text);
    final int? months = match == null ? null : int.tryParse(match.group(1)!);
    if (match == null || months == null || months == 0) {
      return null;
    }
    return _BestBeforeRule(
      months: months,
      startIndex: match.start,
      sourceText: match.group(0)!,
    );
  }
}
