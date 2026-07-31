import 'confidence_breakdown.dart';
import 'date_candidate.dart';
import 'date_confidence_calculator.dart';
import 'date_format_hint.dart';
import 'date_label_classifier.dart';
import 'date_label_kind.dart';
import 'date_label_signal.dart';
import 'date_parser.dart';
import 'date_token_extractor.dart';
import 'date_validation_report.dart';
import 'date_validation_request.dart';
import 'extracted_date_token.dart';
import 'nearest_date_correction.dart';
import 'nearest_date_correction_result.dart';
import 'ocr_confusion_model.dart';
import 'ocr_correction_proposal.dart';
import 'ocr_variant.dart';
import 'parsed_date_value.dart';
import 'validation_disposition.dart';
import 'validation_issue.dart';

part 'src/date_validation_candidate_builder.dart';
part 'src/date_validation_label_resolver.dart';
part 'src/date_validation_report_assembler.dart';
part 'src/date_validation_support.dart';

/// Validates noisy OCR into an explainable expiry-date decision without platform dependencies.
final class DateValidationEngine {
  /// Creates a deterministic engine whose collaborators can be replaced in focused tests.
  DateValidationEngine({
    DateTokenExtractor tokenExtractor = const DateTokenExtractor(),
    DateParser parser = const DateParser(),
    OcrConfusionModel confusionModel = const OcrConfusionModel(),
    DateLabelClassifier labelClassifier = const DateLabelClassifier(),
    DateConfidenceCalculator confidenceCalculator =
        const DateConfidenceCalculator(),
    NearestDateCorrection nearestDateCorrection = const NearestDateCorrection(),
  }) : _candidateBuilder = _DateValidationCandidateBuilder(
         parser: parser,
         confusionModel: confusionModel,
         labelClassifier: labelClassifier,
         nearestDateCorrection: nearestDateCorrection,
       ),
       _labelResolver = const _DateValidationLabelResolver(),
       _reportAssembler = _DateValidationReportAssembler(
         confidenceCalculator: confidenceCalculator,
       ),
       _tokenExtractor = tokenExtractor;

  final DateTokenExtractor _tokenExtractor;
  final _DateValidationCandidateBuilder _candidateBuilder;
  final _DateValidationLabelResolver _labelResolver;
  final _DateValidationReportAssembler _reportAssembler;

  /// Produces all plausible candidates and a confidence-aware expiry decision.
  DateValidationReport validate(DateValidationRequest request) {
    final List<ValidationIssue> reportIssues = <ValidationIssue>[];
    final List<ExtractedDateToken> tokens = _tokenExtractor.extract(
      request.recognizedText,
    );
    if (tokens.isEmpty) {
      return DateValidationReport(
        primaryExpiry: null,
        disposition: ValidationDisposition.rejected,
        candidates: const <DateCandidate>[],
        issues: const <ValidationIssue>[
          ValidationIssue(
            code: ValidationIssueCode.noDateFound,
            message: 'No date-like token was found in the OCR region.',
          ),
        ],
      );
    }

    final List<_CandidateDraft> drafts = <_CandidateDraft>[];
    for (final ExtractedDateToken token in tokens) {
      _candidateBuilder.appendTokenCandidates(
        token,
        request,
        drafts,
        reportIssues,
      );
    }
    if (drafts.isEmpty) {
      return DateValidationReport(
        primaryExpiry: null,
        disposition: ValidationDisposition.rejected,
        candidates: const <DateCandidate>[],
        issues: reportIssues.isEmpty
            ? const <ValidationIssue>[
                ValidationIssue(
                  code: ValidationIssueCode.impossibleDate,
                  message:
                      'Date-like text was found but no calendar-plausible date could be recovered.',
                ),
              ]
            : reportIssues,
      );
    }

    _labelResolver.inferLabels(drafts);
    _labelResolver.appendBestBeforeCandidates(request, drafts, reportIssues);
    _labelResolver.applyChronologyChecks(drafts, reportIssues);

    final List<DateCandidate> candidates = drafts
        .map(
          (_CandidateDraft draft) =>
              _reportAssembler.toCandidate(draft, request),
        )
        .toList(growable: false);
    final DateCandidate? primary = _reportAssembler.selectPrimaryExpiry(
      candidates,
      request,
    );

    return DateValidationReport(
      primaryExpiry: primary,
      disposition: _reportAssembler.dispositionFor(primary, request),
      candidates: candidates,
      issues: reportIssues,
    );
  }
}
