import 'dart:async';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/scanner/domain/capture_guidance.dart';
import 'package:expiro/features/scanner/domain/capture_guidance_policy.dart';
import 'package:expiro/features/scanner/domain/capture_quality.dart';
import 'package:flutter/foundation.dart';

/// Owns live camera capture and produces quality-scored JPEG bursts for recognition.
final class MultiFrameCameraCaptureController {
  /// Opens the first available rear camera and starts lightweight live quality analysis.
  static Future<Result<MultiFrameCameraCaptureController, RecognitionFailure>>
  open() async {
    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty) {
        return const FailureResult<
          MultiFrameCameraCaptureController,
          RecognitionFailure
        >(
          RecognitionFailure(
            message: 'No camera is available on this device.',
            code: 'camera_unavailable',
          ),
        );
      }
      final CameraDescription selected = cameras.firstWhere(
        (CameraDescription camera) =>
            camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final CameraController cameraController = CameraController(
        selected,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await cameraController.initialize();
      final MultiFrameCameraCaptureController controller =
          MultiFrameCameraCaptureController._(cameraController);
      await controller._startQualityStream();
      return Success<MultiFrameCameraCaptureController, RecognitionFailure>(
        controller,
      );
    } on CameraException catch (error) {
      return FailureResult<
        MultiFrameCameraCaptureController,
        RecognitionFailure
      >(
        RecognitionFailure(
          message: 'The camera could not be initialized.',
          code: error.code,
        ),
      );
    } on Object {
      return const FailureResult<
        MultiFrameCameraCaptureController,
        RecognitionFailure
      >(
        RecognitionFailure(
          message: 'The camera could not be initialized.',
          code: 'camera_initialization_failed',
        ),
      );
    }
  }

  MultiFrameCameraCaptureController._(this.cameraController);

  /// Exposes the initialized native controller used by CameraPreview.
  final CameraController cameraController;
  final CaptureGuidancePolicy _guidancePolicy = const CaptureGuidancePolicy();

  /// Emits live guidance updates derived from sampled camera luminance.
  final ValueNotifier<CaptureGuidance> guidance =
      ValueNotifier<CaptureGuidance>(CaptureGuidance.holdSteady);
  CaptureQuality _latestQuality = CaptureQuality(sharpness: 0.35, glare: 0.0);
  bool _streaming = false;
  bool _capturing = false;

  /// Captures between five and ten frames while preserving the latest real-time quality metrics.
  Future<Result<List<ScanFrame>, RecognitionFailure>> captureBurst({
    int frameCount = 7,
  }) async {
    if (_capturing) {
      return const FailureResult<List<ScanFrame>, RecognitionFailure>(
        RecognitionFailure(
          message: 'A capture is already in progress.',
          code: 'capture_in_progress',
        ),
      );
    }
    if (!cameraController.value.isInitialized) {
      return const FailureResult<List<ScanFrame>, RecognitionFailure>(
        RecognitionFailure(
          message: 'The camera is not ready yet.',
          code: 'camera_not_ready',
        ),
      );
    }
    _capturing = true;
    try {
      await _stopQualityStream();
      final int targetCount = frameCount.clamp(5, 10);
      final List<ScanFrame> frames = <ScanFrame>[];
      for (var index = 0; index < targetCount; index += 1) {
        final XFile file = await cameraController.takePicture();
        final DateTime capturedAt = DateTime.now().toUtc();
        frames.add(
          ScanFrame(
            id: 'frame-${capturedAt.microsecondsSinceEpoch}-$index',
            filePath: file.path,
            capturedAt: capturedAt,
            sharpness: _latestQuality.sharpness,
            glare: _latestQuality.glare,
          ),
        );
        if (index < targetCount - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 120));
        }
      }
      return Success<List<ScanFrame>, RecognitionFailure>(frames);
    } on CameraException catch (error) {
      return FailureResult<List<ScanFrame>, RecognitionFailure>(
        RecognitionFailure(
          message: 'The camera could not capture the expiry label.',
          code: error.code,
        ),
      );
    } on Object {
      return const FailureResult<List<ScanFrame>, RecognitionFailure>(
        RecognitionFailure(
          message: 'The camera could not capture the expiry label.',
          code: 'camera_capture_failed',
        ),
      );
    } finally {
      _capturing = false;
      await _startQualityStream();
    }
  }

  /// Releases camera and notifier resources when the scanner screen is disposed.
  Future<void> dispose() async {
    await _stopQualityStream();
    guidance.dispose();
    await cameraController.dispose();
  }

  Future<void> _startQualityStream() async {
    if (_streaming || !cameraController.value.isInitialized) {
      return;
    }
    await cameraController.startImageStream(_onCameraImage);
    _streaming = true;
  }

  Future<void> _stopQualityStream() async {
    if (!_streaming) {
      return;
    }
    await cameraController.stopImageStream();
    _streaming = false;
  }

  void _onCameraImage(CameraImage image) {
    if (image.planes.isEmpty) {
      return;
    }
    final Uint8List bytes = image.planes.first.bytes;
    if (bytes.isEmpty) {
      return;
    }
    final int stride = max(1, bytes.length ~/ 1500);
    var sampleCount = 0;
    var brightCount = 0;
    var sum = 0.0;
    for (var index = 0; index < bytes.length; index += stride) {
      final int luminance = bytes[index];
      sampleCount += 1;
      sum += luminance;
      if (luminance >= 245) {
        brightCount += 1;
      }
    }
    if (sampleCount == 0) {
      return;
    }
    final double mean = sum / sampleCount;
    var varianceSum = 0.0;
    for (var index = 0; index < bytes.length; index += stride) {
      final double delta = bytes[index] - mean;
      varianceSum += delta * delta;
    }
    final double contrast = sqrt(varianceSum / sampleCount) / 80.0;
    _latestQuality = CaptureQuality(
      sharpness: contrast.clamp(0.0, 1.0).toDouble(),
      glare: brightCount / sampleCount,
    );
    final CaptureGuidance next = _guidancePolicy.guidanceFor(_latestQuality);
    if (guidance.value != next) {
      guidance.value = next;
    }
  }
}
