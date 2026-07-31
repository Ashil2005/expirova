import 'package:expiro/core/permissions/app_permission_status.dart';
import 'package:flutter/material.dart';

/// Explains camera access before the operating-system prompt interrupts a scan.
class CameraPermissionCard extends StatelessWidget {
  /// Creates a denial-safe action card for opening the live scanner camera.
  const CameraPermissionCard({
    super.key,
    required this.status,
    required this.isRequesting,
    required this.onRequest,
    required this.onOpenSettings,
  });

  /// Supplies the latest real platform permission state.
  final AppPermissionStatus status;

  /// Prevents duplicate native requests while Android displays its prompt.
  final bool isRequesting;

  /// Requests camera access after the rationale has been shown.
  final VoidCallback onRequest;

  /// Opens Android settings for the permanently denied path.
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final bool settingsRequired =
        status == AppPermissionStatus.permanentlyDenied ||
        status == AppPermissionStatus.restricted;
    final String message = settingsRequired
        ? 'Camera access is blocked in Android settings. Enable it there to scan expiry labels.'
        : 'Expiro needs camera access to scan expiry labels. You can still browse inventory without it.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(Icons.camera_alt_outlined),
                SizedBox(width: 12),
                Text('Camera access'),
              ],
            ),
            const SizedBox(height: 12),
            Text(message),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: isRequesting
                  ? null
                  : settingsRequired
                  ? onOpenSettings
                  : onRequest,
              icon: isRequesting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      settingsRequired
                          ? Icons.settings_outlined
                          : Icons.camera_alt_outlined,
                    ),
              label: Text(
                isRequesting
                    ? 'Checking access...'
                    : settingsRequired
                    ? 'Open app settings'
                    : 'Allow camera',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
