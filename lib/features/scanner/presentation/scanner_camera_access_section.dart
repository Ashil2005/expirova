import 'package:expiro/core/permissions/app_permission_status.dart';
import 'package:expiro/features/scanner/presentation/camera_permission_card.dart';
import 'package:expiro/features/scanner/presentation/multi_frame_camera_capture_controller.dart';
import 'package:expiro/features/scanner/presentation/scanner_camera_panel.dart';
import 'package:flutter/material.dart';

/// Groups camera preview and permission actions so the scanner screen stays focused on workflow state.
class ScannerCameraAccessSection extends StatelessWidget {
  /// Creates the preview and the appropriate user-safe camera access action.
  const ScannerCameraAccessSection({
    super.key,
    required this.camera,
    required this.permission,
    required this.errorMessage,
    required this.isRequesting,
    required this.onRequest,
    required this.onOpenSettings,
    required this.onRetry,
  });

  /// Supplies the initialized preview controller when hardware access is available.
  final MultiFrameCameraCaptureController? camera;

  /// Supplies the current permission state read from the platform.
  final AppPermissionStatus permission;

  /// Supplies the safe camera initialization error, when one occurred.
  final String? errorMessage;

  /// Prevents duplicate user actions while a platform request or initialization is active.
  final bool isRequesting;

  /// Requests camera permission after the rationale card is shown.
  final VoidCallback onRequest;

  /// Opens app settings when Android can no longer show a camera prompt.
  final VoidCallback onOpenSettings;

  /// Retries camera initialization after permission was granted but the hardware failed.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final bool cameraGranted = permission == AppPermissionStatus.granted;
    return Column(
      children: <Widget>[
        ScannerCameraPanel(
          camera: camera,
          errorMessage: camera == null && !cameraGranted
              ? 'Allow camera access to start the live preview.'
              : errorMessage,
          colorScheme: Theme.of(context).colorScheme,
        ),
        const SizedBox(height: 16),
        if (camera == null && !cameraGranted)
          CameraPermissionCard(
            status: permission,
            isRequesting: isRequesting,
            onRequest: onRequest,
            onOpenSettings: onOpenSettings,
          ),
        if (camera == null && cameraGranted)
          FilledButton.icon(
            onPressed: isRequesting ? null : onRetry,
            icon: const Icon(Icons.refresh_outlined),
            label: const Text('Retry camera'),
          ),
        if (camera == null) const SizedBox(height: 16),
      ],
    );
  }
}
