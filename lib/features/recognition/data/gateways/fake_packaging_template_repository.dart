import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/domain/packaging_template.dart';
import 'package:expiro/features/recognition/domain/packaging_template_repository.dart';
import 'package:expiro/features/validation/domain/date_format_hint.dart';

/// Provides useful barcode packaging context during development before catalog sync exists.
final class FakePackagingTemplateRepository
    implements PackagingTemplateRepository {
  /// Creates a deterministic repository with common consumer-packaged-goods conventions.
  const FakePackagingTemplateRepository();

  @override
  Future<Result<PackagingTemplate?, StorageFailure>> findByBarcode(
    String barcode,
  ) async {
    if (barcode.trim().isEmpty) {
      return const Success<PackagingTemplate?, StorageFailure>(null);
    }
    return Success<PackagingTemplate?, StorageFailure>(
      PackagingTemplate(
        id: 'template-$barcode',
        barcode: barcode,
        expectedFormats: const <DateFormatHint>[
          DateFormatHint.dayMonthYear,
          DateFormatHint.textualMonthYear,
        ],
        expectedLabelHint: 'Look near the lower back-panel dot-matrix label.',
        historicalCorrectionHints: const <String>['O?0', 'B?8'],
      ),
    );
  }
}
