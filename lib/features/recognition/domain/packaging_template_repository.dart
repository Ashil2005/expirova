import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'packaging_template.dart';

/// Retrieves barcode-derived packaging expectations without exposing catalog implementation.
abstract interface class PackagingTemplateRepository {
  /// Finds a template for a normalized barcode or returns null when no context is known.
  Future<Result<PackagingTemplate?, StorageFailure>> findByBarcode(
    String barcode,
  );
}
