import 'package:camera/camera.dart';
import 'package:expiro/core/diagnostics/device_diagnostics_gateway.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Reads device capability through real plugins so a field report reflects installed hardware.
final class FlutterDeviceDiagnosticsGateway
    implements DeviceDiagnosticsGateway {
  /// Creates the direct plugin inspector used only from the diagnostics route.
  const FlutterDeviceDiagnosticsGateway();

  @override
  Future<String> inspectBarcodeRecognition() async {
    try {
      final BarcodeScanner scanner = BarcodeScanner();
      await scanner.close();
      return 'Available (barcode bridge initialized)';
    } on Object {
      return 'Unavailable (barcode bridge could not initialize)';
    }
  }

  @override
  Future<String> inspectCamera() async {
    CameraController? controller;
    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty) {
        return 'Unavailable (no cameras reported)';
      }
      final CameraDescription preferred = cameras.firstWhere(
        (CameraDescription camera) =>
            camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        preferred,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      final Size? size = controller.value.previewSize;
      final String resolution = size == null
          ? 'resolution unavailable'
          : '${size.width.round()}x${size.height.round()}';
      return 'Available (${cameras.length} cameras; ${preferred.lensDirection.name}; $resolution)';
    } on Object {
      return 'Unavailable (camera initialization failed)';
    } finally {
      await controller?.dispose();
    }
  }

  @override
  Future<String> inspectTextRecognition() async {
    try {
      final TextRecognizer recognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      await recognizer.close();
      return 'Available (Latin text bridge initialized)';
    } on Object {
      return 'Unavailable (text bridge could not initialize)';
    }
  }
}
