import 'dart:convert';
import 'dart:io';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';

/// Calls the FastAPI heavy path with base64 JPEG frames and validates returned OCR locally.
final class FastApiCloudRecognitionGateway implements CloudRecognitionGateway {
  /// Creates the gateway with typed transport and pure validation collaborators.
  FastApiCloudRecognitionGateway({
    required ApiClient apiClient,
    DateValidationEngine? validationEngine,
    DateTime Function()? now,
  }) : _apiClient = apiClient,
       _validationEngine = validationEngine ?? DateValidationEngine(),
       _now = now ?? DateTime.now;

  final ApiClient _apiClient;
  final DateValidationEngine _validationEngine;
  final DateTime Function() _now;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    try {
      final List<Map<String, String>> frames = await _encodeFrames(
        input.frames,
      );
      final Result<ApiResponse, NetworkFailure> response = await _apiClient
          .send(
            ApiRequest(
              method: 'POST',
              path: '/v1/recognition/expiry',
              queueWhenOffline: false,
              body: <String, Object?>{
                'barcode': input.barcode,
                'frames': frames,
                'template': input.packagingTemplate == null
                    ? null
                    : <String, Object?>{
                        'id': input.packagingTemplate!.id,
                        'expected_formats': input
                            .packagingTemplate!
                            .expectedFormats
                            .map((format) => format.name)
                            .toList(growable: false),
                        'expected_label_hint':
                            input.packagingTemplate!.expectedLabelHint,
                      },
              },
            ),
          );
      return response.fold(
        onSuccess: (ApiResponse value) => _mapResponse(value, input),
        onFailure: (NetworkFailure failure) =>
            FailureResult<RecognitionResult, RecognitionFailure>(
              RecognitionFailure(
                message: 'Cloud recognition is unavailable. ${failure.message}',
                code: failure.code ?? 'cloud_recognition_failed',
              ),
            ),
      );
    } on Object {
      return const FailureResult<RecognitionResult, RecognitionFailure>(
        RecognitionFailure(
          message: 'Cloud recognition could not prepare the captured frames.',
          code: 'cloud_frame_encoding_failed',
        ),
      );
    }
  }

  Future<List<Map<String, String>>> _encodeFrames(
    List<ScanFrame> frames,
  ) async {
    final List<Map<String, String>> encoded = <Map<String, String>>[];
    for (final ScanFrame frame in frames.take(10)) {
      final List<int> bytes = await File(frame.filePath).readAsBytes();
      encoded.add(<String, String>{
        'id': frame.id,
        'jpeg_base64': base64Encode(bytes),
      });
    }
    return encoded;
  }

  Result<RecognitionResult, RecognitionFailure> _mapResponse(
    ApiResponse response,
    RecognitionInput input,
  ) {
    final Object? payload = response.data;
    if (payload is! Map<Object?, Object?>) {
      return const FailureResult<RecognitionResult, RecognitionFailure>(
        RecognitionFailure(
          message: 'The recognition service returned an invalid response.',
          code: 'cloud_invalid_response',
        ),
      );
    }
    final Object? rawTextValue = payload['raw_text'] ?? payload['rawText'];
    if (rawTextValue is! String || rawTextValue.trim().isEmpty) {
      return const FailureResult<RecognitionResult, RecognitionFailure>(
        RecognitionFailure(
          message:
              'The recognition service did not recover readable expiry text.',
          code: 'cloud_no_text',
        ),
      );
    }
    final Object? confidenceValue = payload['confidence'];
    final double upstreamConfidence = confidenceValue is num
        ? confidenceValue.toDouble().clamp(0.0, 1.0).toDouble()
        : 0.85;
    final Object? barcodeValue = payload['barcode'];
    final String? barcode = barcodeValue is String
        ? barcodeValue
        : input.barcode;
    final validation = _validationEngine.validate(
      DateValidationRequest(
        recognizedText: rawTextValue,
        referenceDate: _now().toUtc(),
        ocrConfidence: upstreamConfidence,
        confirmationThreshold: input.preferences.confirmationThreshold,
        expectedFormats: input.packagingTemplate?.expectedFormats ?? const [],
      ),
    );
    return Success<RecognitionResult, RecognitionFailure>(
      RecognitionResult(
        barcode: barcode,
        rawText: rawTextValue,
        validation: validation,
        source: RecognitionSource.cloud,
        confidence: (validation.confidence * 0.7 + upstreamConfidence * 0.3)
            .clamp(0.0, 1.0)
            .toDouble(),
        templateId: input.packagingTemplate?.id,
        guidance: const <String>[
          'Enhanced multi-frame analysis completed by the recognition service.',
        ],
      ),
    );
  }
}
