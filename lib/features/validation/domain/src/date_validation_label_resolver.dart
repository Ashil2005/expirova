part of '../date_validation_engine.dart';

class _DateValidationLabelResolver {
  const _DateValidationLabelResolver();

  void inferLabels(List<_CandidateDraft> drafts) {
    final List<_CandidateDraft> relevant = drafts
        .where((_CandidateDraft draft) => draft.label != DateLabelKind.batchLot)
        .toList(growable: false);
    final List<_CandidateDraft> unknown = relevant
        .where((_CandidateDraft draft) => draft.label == DateLabelKind.unknown)
        .toList(growable: false);
    if (unknown.isEmpty) {
      return;
    }

    final List<List<_CandidateDraft>> groups = _groupByStart(unknown);
    final List<_CandidateDraft> manufacture = relevant
        .where(
          (_CandidateDraft draft) => draft.label == DateLabelKind.manufacture,
        )
        .toList(growable: false);
    final List<_CandidateDraft> expiry = relevant
        .where((_CandidateDraft draft) => draft.label == DateLabelKind.expiry)
        .toList(growable: false);

    if (manufacture.isNotEmpty) {
      final DateTime latestManufacture = manufacture
          .map((_CandidateDraft draft) => draft.value.date)
          .reduce(_laterDate);
      for (final List<_CandidateDraft> group in groups) {
        final DateLabelKind label =
            _representativeDate(group).isBefore(latestManufacture)
            ? DateLabelKind.manufacture
            : DateLabelKind.expiry;
        _markInferred(group, label);
      }
      return;
    }

    if (expiry.isNotEmpty) {
      final DateTime earliestExpiry = expiry
          .map((_CandidateDraft draft) => draft.value.date)
          .reduce(_earlierDate);
      for (final List<_CandidateDraft> group in groups) {
        final DateLabelKind label =
            _representativeDate(group).isAfter(earliestExpiry)
            ? DateLabelKind.expiry
            : DateLabelKind.manufacture;
        _markInferred(group, label);
      }
      return;
    }

    groups.sort(
      (List<_CandidateDraft> left, List<_CandidateDraft> right) =>
          _representativeDate(left).compareTo(_representativeDate(right)),
    );
    if (groups.length == 1) {
      _markInferred(groups.single, DateLabelKind.expiry);
      return;
    }
    _markInferred(groups.first, DateLabelKind.manufacture);
    _markInferred(groups.last, DateLabelKind.expiry);
  }

  void appendBestBeforeCandidates(
    DateValidationRequest request,
    List<_CandidateDraft> drafts,
    List<ValidationIssue> reportIssues,
  ) {
    final _BestBeforeRule? rule = _BestBeforeRule.extract(
      request.recognizedText,
    );
    if (rule == null) {
      return;
    }
    final List<_CandidateDraft> manufacture = drafts
        .where(
          (_CandidateDraft draft) => draft.label == DateLabelKind.manufacture,
        )
        .toList(growable: false);
    if (manufacture.isEmpty) {
      reportIssues.add(
        const ValidationIssue(
          code: ValidationIssueCode.missingManufactureDate,
          message:
              'Best-before months were found without a manufacture date to anchor them.',
        ),
      );
      return;
    }
    manufacture.sort(
      (_CandidateDraft left, _CandidateDraft right) =>
          (left.startIndex - rule.startIndex).abs().compareTo(
            (right.startIndex - rule.startIndex).abs(),
          ),
    );
    final _CandidateDraft source = manufacture.first;
    final DateTime derivedDate = _addMonthsClamped(
      source.value.date,
      rule.months,
    );
    drafts.add(
      _CandidateDraft(
        value: ParsedDateValue(
          date: derivedDate,
          precision: source.value.precision,
          format: DateFormatHint.bestBeforeMonthsFromManufacture,
        ),
        sourceText: rule.sourceText,
        normalizedText: '${source.normalizedText}+${rule.months}M',
        startIndex: rule.startIndex,
        signal: const DateLabelSignal(
          label: DateLabelKind.expiry,
          score: 0.98,
          keyword: 'BEST BEFORE',
          distance: 0,
        ),
        correction: null,
      ),
    );
  }

  void applyChronologyChecks(
    List<_CandidateDraft> drafts,
    List<ValidationIssue> reportIssues,
  ) {
    final List<_CandidateDraft> manufacture = drafts
        .where(
          (_CandidateDraft draft) => draft.label == DateLabelKind.manufacture,
        )
        .toList(growable: false);
    final List<_CandidateDraft> expiry = drafts
        .where((_CandidateDraft draft) => draft.label == DateLabelKind.expiry)
        .toList(growable: false);
    for (final _CandidateDraft expiryDraft in expiry) {
      for (final _CandidateDraft manufactureDraft in manufacture) {
        if (!expiryDraft.value.date.isBefore(manufactureDraft.value.date)) {
          continue;
        }
        _markChronologicalConflict(expiryDraft, manufactureDraft);
      }
    }
    if (drafts.any((_CandidateDraft draft) => draft.chronologicalConflict)) {
      reportIssues.add(
        const ValidationIssue(
          code: ValidationIssueCode.chronologicalConflict,
          message: 'An expiry candidate occurs before a manufacture candidate.',
        ),
      );
    }
  }

  static void _markChronologicalConflict(
    _CandidateDraft expiry,
    _CandidateDraft manufacture,
  ) {
    const ValidationIssue conflictIssue = ValidationIssue(
      code: ValidationIssueCode.chronologicalConflict,
      message: 'Expiry occurs before the associated manufacture date.',
    );
    expiry.chronologicalConflict = true;
    manufacture.chronologicalConflict = true;
    expiry.issues.add(conflictIssue);
    manufacture.issues.add(conflictIssue);
  }

  static List<List<_CandidateDraft>> _groupByStart(
    List<_CandidateDraft> drafts,
  ) {
    final Map<int, List<_CandidateDraft>> grouped =
        <int, List<_CandidateDraft>>{};
    for (final _CandidateDraft draft in drafts) {
      grouped
          .putIfAbsent(draft.startIndex, () => <_CandidateDraft>[])
          .add(draft);
    }
    return grouped.values.toList(growable: false);
  }

  static DateTime _representativeDate(List<_CandidateDraft> group) {
    return group
        .map((_CandidateDraft draft) => draft.value.date)
        .reduce(_earlierDate);
  }

  static DateTime _earlierDate(DateTime left, DateTime right) {
    return left.isBefore(right) ? left : right;
  }

  static DateTime _laterDate(DateTime left, DateTime right) {
    return left.isAfter(right) ? left : right;
  }

  static void _markInferred(List<_CandidateDraft> drafts, DateLabelKind label) {
    for (final _CandidateDraft draft in drafts) {
      draft.label = label;
      draft.inferredLabel = true;
      draft.issues.add(
        ValidationIssue(
          code: ValidationIssueCode.inferredLabel,
          message:
              'The ${label.name} label was inferred from date ordering and nearby evidence.',
        ),
      );
    }
  }

  static DateTime _addMonthsClamped(DateTime source, int months) {
    final int monthOffset = source.month - 1 + months;
    final int year = source.year + (monthOffset ~/ 12);
    final int month = (monthOffset % 12) + 1;
    final int maximumDay = DateTime.utc(year, month + 1, 0).day;
    final int day = source.day > maximumDay ? maximumDay : source.day;
    return DateTime.utc(year, month, day);
  }
}
