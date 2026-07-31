part of '../date_validation_engine.dart';

class _DateValidationCandidateBuilder {
  const _DateValidationCandidateBuilder({
    required DateParser parser,
    required OcrConfusionModel confusionModel,
    required DateLabelClassifier labelClassifier,
    required NearestDateCorrection nearestDateCorrection,
  }) : _parser = parser,
       _confusionModel = confusionModel,
       _labelClassifier = labelClassifier,
       _nearestDateCorrection = nearestDateCorrection;

  final DateParser _parser;
  final OcrConfusionModel _confusionModel;
  final DateLabelClassifier _labelClassifier;
  final NearestDateCorrection _nearestDateCorrection;

  void appendTokenCandidates(
    ExtractedDateToken token,
    DateValidationRequest request,
    List<_CandidateDraft> drafts,
    List<ValidationIssue> reportIssues,
  ) {
    final DateLabelSignal signal = _labelClassifier.classify(
      text: request.recognizedText,
      tokenStart: token.startIndex,
      tokenEnd: token.endIndex,
    );
    final List<OcrVariant> variants = _confusionModel.variants(token.text);
    final OcrVariant original = variants.firstWhere(
      (OcrVariant variant) => variant.cost == 0,
    );
    final List<ParsedDateValue> directValues = _parser.parse(
      token: original.text,
      referenceDate: request.referenceDate,
    );
    final Iterable<OcrVariant> parseVariants = directValues.isEmpty
        ? variants.where((OcrVariant variant) => variant.cost > 0)
        : <OcrVariant>[original];
    final Map<String, _CandidateDraft> bestByDate = <String, _CandidateDraft>{};

    for (final OcrVariant variant in parseVariants) {
      final List<ParsedDateValue> values = variant.cost == 0
          ? directValues
          : _parser.parse(
              token: variant.text,
              referenceDate: request.referenceDate,
            );
      for (final ParsedDateValue value in values) {
        final OcrCorrectionProposal? correction = variant.cost == 0
            ? null
            : OcrCorrectionProposal(
                originalToken: token.text,
                suggestedToken: variant.text,
                editCost: variant.cost,
                substitutions: variant.substitutions,
              );
        final _CandidateDraft draft = _CandidateDraft(
          value: value,
          sourceText: token.text,
          normalizedText: variant.text,
          startIndex: token.startIndex,
          signal: signal,
          correction: correction,
        );
        final String key =
            '${value.date.toIso8601String()}-${value.precision.name}';
        final _CandidateDraft? existing = bestByDate[key];
        if (existing == null || _isBetterDraft(draft, existing)) {
          bestByDate[key] = draft;
        }
      }
    }

    if (bestByDate.isEmpty) {
      _appendNearestCorrection(token, request, signal, drafts, reportIssues);
      return;
    }

    final List<_CandidateDraft> parsed = bestByDate.values.toList(
      growable: false,
    );
    if (parsed.length > 1) {
      for (final _CandidateDraft draft in parsed) {
        draft.issues.add(
          const ValidationIssue(
            code: ValidationIssueCode.ambiguousFormat,
            message:
                'The numeric date order is ambiguous without template context.',
          ),
        );
      }
    }
    for (final _CandidateDraft draft in parsed) {
      if (draft.correction != null) {
        draft.issues.add(
          const ValidationIssue(
            code: ValidationIssueCode.correctionProposed,
            message:
                'Known OCR character confusions were corrected before parsing.',
          ),
        );
      }
      if (draft.label == DateLabelKind.batchLot) {
        draft.issues.add(
          const ValidationIssue(
            code: ValidationIssueCode.batchLotExcluded,
            message:
                'A batch or lot-associated date is excluded from expiry selection.',
          ),
        );
      }
      drafts.add(draft);
    }
  }

  void _appendNearestCorrection(
    ExtractedDateToken token,
    DateValidationRequest request,
    DateLabelSignal signal,
    List<_CandidateDraft> drafts,
    List<ValidationIssue> reportIssues,
  ) {
    final NearestDateCorrectionResult? correction = _nearestDateCorrection.find(
      token: token.text,
      referenceDate: request.referenceDate,
      expectedFormats: request.expectedFormats,
    );
    if (correction == null) {
      reportIssues.add(
        ValidationIssue(
          code: ValidationIssueCode.impossibleDate,
          message: 'The token "${token.text}" is not a possible calendar date.',
        ),
      );
      return;
    }
    final _CandidateDraft corrected = _CandidateDraft(
      value: correction.value,
      sourceText: token.text,
      normalizedText: correction.proposal.suggestedToken,
      startIndex: token.startIndex,
      signal: signal,
      correction: correction.proposal,
    );
    corrected.issues.add(
      ValidationIssue(
        code: ValidationIssueCode.correctionProposed,
        message:
            'OCR token "${token.text}" was corrected to "${correction.proposal.suggestedToken}".',
      ),
    );
    drafts.add(corrected);
    reportIssues.add(
      ValidationIssue(
        code: ValidationIssueCode.impossibleDate,
        message:
            'The token "${token.text}" required a nearest plausible date correction.',
      ),
    );
  }

  static bool _isBetterDraft(
    _CandidateDraft candidate,
    _CandidateDraft current,
  ) {
    final double candidateCost = candidate.correction?.editCost ?? 0;
    final double currentCost = current.correction?.editCost ?? 0;
    if (candidateCost != currentCost) {
      return candidateCost < currentCost;
    }
    return candidate.value.format.index < current.value.format.index;
  }
}
