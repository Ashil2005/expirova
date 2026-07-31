import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/services/scanner_recognition_workflow.dart';
import 'package:expiro/features/recognition/domain/expiry_recognition_service.dart';
import 'package:expiro/features/recognition/domain/packaging_template.dart';
import 'package:expiro/features/recognition/domain/packaging_template_repository.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/validation/domain/date_format_hint.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'reruns recognition with barcode packaging context when available',
    () async {
      final _RecognitionService service =
          _RecognitionService(<Result<RecognitionResult, RecognitionFailure>>[
            Success<RecognitionResult, RecognitionFailure>(_recognition()),
            Success<RecognitionResult, RecognitionFailure>(_recognition()),
          ]);
      final _TemplateRepository templates = _TemplateRepository(
        Success<PackagingTemplate?, StorageFailure>(_template()),
      );
      final ScannerRecognitionWorkflow workflow = ScannerRecognitionWorkflow(
        recognitionService: service,
        templateRepository: templates,
      );

      final result = await workflow.recognizeBurst(
        frames: _frames(),
        preferences: _preferences(),
      );

      expect(
        result.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(service.inputs, hasLength(2));
      expect(service.inputs.last.packagingTemplate?.id, 'template-1');
      expect(templates.calls, 1);
    },
  );

  test(
    'preserves the first pass when no barcode, template, or lookup exists',
    () async {
      final _RecognitionService noBarcode =
          _RecognitionService(<Result<RecognitionResult, RecognitionFailure>>[
            Success<RecognitionResult, RecognitionFailure>(
              _recognition(barcode: null),
            ),
          ]);
      final _TemplateRepository templates = _TemplateRepository(
        const Success<PackagingTemplate?, StorageFailure>(null),
      );
      final ScannerRecognitionWorkflow noBarcodeWorkflow =
          ScannerRecognitionWorkflow(
            recognitionService: noBarcode,
            templateRepository: templates,
          );
      final noBarcodeResult = await noBarcodeWorkflow.recognizeBurst(
        frames: _frames(),
        preferences: _preferences(),
      );
      expect(
        noBarcodeResult.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(templates.calls, 0);

      final _RecognitionService lookupFailed = _RecognitionService(
        <Result<RecognitionResult, RecognitionFailure>>[
          Success<RecognitionResult, RecognitionFailure>(_recognition()),
        ],
      );
      final ScannerRecognitionWorkflow fallbackWorkflow =
          ScannerRecognitionWorkflow(
            recognitionService: lookupFailed,
            templateRepository: _TemplateRepository(
              const FailureResult<PackagingTemplate?, StorageFailure>(
                StorageFailure(
                  message: 'Unavailable',
                  code: 'template_unavailable',
                ),
              ),
            ),
          );
      final fallback = await fallbackWorkflow.recognizeBurst(
        frames: _frames(),
        preferences: _preferences(),
      );
      expect(
        fallback.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(lookupFailed.inputs, hasLength(1));
    },
  );

  test(
    'preserves a typed recognition failure without looking up templates',
    () async {
      final _RecognitionService service =
          _RecognitionService(<Result<RecognitionResult, RecognitionFailure>>[
            const FailureResult<RecognitionResult, RecognitionFailure>(
              RecognitionFailure(message: 'No text', code: 'no_text'),
            ),
          ]);
      final _TemplateRepository templates = _TemplateRepository(
        const Success<PackagingTemplate?, StorageFailure>(null),
      );
      final ScannerRecognitionWorkflow workflow = ScannerRecognitionWorkflow(
        recognitionService: service,
        templateRepository: templates,
      );

      final result = await workflow.recognizeBurst(
        frames: _frames(),
        preferences: _preferences(),
      );

      expect(
        result.fold(onSuccess: (_) => '', onFailure: (failure) => failure.code),
        'no_text',
      );
      expect(templates.calls, 0);
    },
  );
}

final class _RecognitionService implements ExpiryRecognitionService {
  _RecognitionService(this._results);

  final List<Result<RecognitionResult, RecognitionFailure>> _results;
  final List<RecognitionInput> inputs = <RecognitionInput>[];

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    inputs.add(input);
    return _results.removeAt(0);
  }
}

final class _TemplateRepository implements PackagingTemplateRepository {
  _TemplateRepository(this._result);

  final Result<PackagingTemplate?, StorageFailure> _result;
  int calls = 0;

  @override
  Future<Result<PackagingTemplate?, StorageFailure>> findByBarcode(
    String barcode,
  ) async {
    calls += 1;
    return _result;
  }
}

RecognitionResult _recognition({String? barcode = '8901234567890'}) {
  const String text = 'EXP 31/08/2027';
  return RecognitionResult(
    barcode: barcode,
    rawText: text,
    validation: DateValidationEngine().validate(
      DateValidationRequest(
        recognizedText: text,
        referenceDate: DateTime.utc(2026, 7, 31),
      ),
    ),
    source: RecognitionSource.fake,
    confidence: 0.9,
  );
}

PackagingTemplate _template() {
  return PackagingTemplate(
    id: 'template-1',
    barcode: '8901234567890',
    expectedFormats: const <DateFormatHint>[DateFormatHint.dayMonthYear],
  );
}

List<ScanFrame> _frames() {
  return <ScanFrame>[
    ScanFrame(
      id: 'frame-1',
      filePath: '/tmp/frame.jpg',
      capturedAt: DateTime.utc(2026, 7, 31),
      sharpness: 0.9,
      glare: 0.1,
    ),
  ];
}

RecognitionPreferences _preferences() {
  return RecognitionPreferences(
    mode: RecognitionMode.balanced,
    allowCloudProcessing: true,
    cloudEscalationThreshold: 0.78,
    confirmationThreshold: 0.75,
  );
}
