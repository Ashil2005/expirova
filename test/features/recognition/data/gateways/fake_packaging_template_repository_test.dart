import 'package:expiro/features/recognition/data/gateways/fake_packaging_template_repository.dart';
import 'package:expiro/features/recognition/domain/packaging_template.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'returns no context for blank barcodes and useful template context otherwise',
    () async {
      const FakePackagingTemplateRepository repository =
          FakePackagingTemplateRepository();

      final blank = await repository.findByBarcode('  ');
      final known = await repository.findByBarcode('8901234567890');

      expect(
        blank.fold(onSuccess: (value) => value, onFailure: (_) => null),
        isNull,
      );
      expect(
        known.fold(
          onSuccess: (PackagingTemplate? value) =>
              value?.expectedFormats.length,
          onFailure: (_) => 0,
        ),
        2,
      );
    },
  );
}
