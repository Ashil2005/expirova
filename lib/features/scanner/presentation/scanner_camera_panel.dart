import 'package:camera/camera.dart';
import 'package:expiro/features/scanner/domain/capture_guidance.dart';
import 'package:expiro/features/scanner/presentation/multi_frame_camera_capture_controller.dart';
import 'package:flutter/material.dart';

/// Renders the live camera preview, label target, and actionable quality guidance.
class ScannerCameraPanel extends StatelessWidget {
  /// Creates a camera panel around the active capture controller or its fallback state.
  const ScannerCameraPanel({
    super.key,
    required this.camera,
    required this.errorMessage,
    required this.colorScheme,
  });

  /// Supplies the live camera adapter when initialization succeeded.
  final MultiFrameCameraCaptureController? camera;

  /// Supplies the safe user-facing reason when camera initialization was unavailable.
  final String? errorMessage;

  /// Supplies the surrounding theme colors without retaining BuildContext state.
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    if (camera == null) {
      return _CameraFallback(
        message: errorMessage ?? 'Preparing the camera...',
        colorScheme: colorScheme,
      );
    }
    return Semantics(
      label: 'Live expiry label camera preview',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: camera!.cameraController.value.aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              CameraPreview(camera!.cameraController),
              const _LabelTargetOverlay(),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: ValueListenableBuilder<CaptureGuidance>(
                  valueListenable: camera!.guidance,
                  builder:
                      (
                        BuildContext context,
                        CaptureGuidance guidance,
                        Widget? child,
                      ) {
                        return _GuidanceBanner(
                          guidance: guidance,
                          colorScheme: colorScheme,
                        );
                      },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraFallback extends StatelessWidget {
  const _CameraFallback({required this.message, required this.colorScheme});

  final String message;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: colorScheme.surfaceContainerHighest,
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.camera_alt_outlined, color: colorScheme.primary, size: 56),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _LabelTargetOverlay extends StatelessWidget {
  const _LabelTargetOverlay();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 260,
        height: 150,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

class _GuidanceBanner extends StatelessWidget {
  const _GuidanceBanner({required this.guidance, required this.colorScheme});

  final CaptureGuidance guidance;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final IconData icon = switch (guidance) {
      CaptureGuidance.ready => Icons.check_circle_outline,
      CaptureGuidance.holdSteady => Icons.pan_tool_alt_outlined,
      CaptureGuidance.moveCloser => Icons.zoom_in,
      CaptureGuidance.glareDetected => Icons.wb_sunny_outlined,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: colorScheme.inverseSurface.withValues(alpha: 0.88),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: colorScheme.onInverseSurface),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                guidance.message,
                style: TextStyle(color: colorScheme.onInverseSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
