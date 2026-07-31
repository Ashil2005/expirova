import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('maps a successful value while preserving the failure type', () {
      final Result<int, ValidationFailure> result =
          const Success<int, ValidationFailure>(2);
      final Result<String, ValidationFailure> mapped = result.map(
        (int value) => 'value:$value',
      );

      expect(
        mapped.fold(
          onSuccess: (String value) => value,
          onFailure: (ValidationFailure failure) => failure.message,
        ),
        'value:2',
      );
    });

    test('preserves a failure when the unavailable success type changes', () {
      const ValidationFailure failure = ValidationFailure(
        message: 'Unreadable expiry',
      );
      final Result<int, ValidationFailure> result =
          const FailureResult<int, ValidationFailure>(failure);
      final Result<String, ValidationFailure> mapped = result.map(
        (int value) => 'value:$value',
      );

      expect(
        mapped.fold(
          onSuccess: (String value) => value,
          onFailure: (ValidationFailure error) => error.message,
        ),
        'Unreadable expiry',
      );
    });

    test('fold requires callers to handle both outcomes explicitly', () {
      final Result<int, ValidationFailure> result =
          const Success<int, ValidationFailure>(7);

      expect(
        result.fold(
          onSuccess: (int value) => value * 2,
          onFailure: (ValidationFailure failure) => -1,
        ),
        14,
      );
    });
  });
}
