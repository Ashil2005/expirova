import 'dart:async';

import 'package:expiro/core/di/failure_recorder_provider.dart';
import 'package:expiro/core/di/permission_providers.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/permissions/app_permission_status.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/features/accessibility/presentation/accessibility_providers.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/presentation/recognition_providers.dart';
import 'package:expiro/features/scanner/data/services/scan_confirmation_coordinator.dart';
import 'package:expiro/features/scanner/presentation/multi_frame_camera_capture_controller.dart';
import 'package:expiro/features/scanner/presentation/scanner_burst_recognizer.dart';
import 'package:expiro/features/scanner/presentation/scanner_camera_access_section.dart';
import 'package:expiro/features/scanner/presentation/scanner_confirmation_message.dart';
import 'package:expiro/features/scanner/presentation/scanner_confirmation_providers.dart';
import 'package:expiro/features/scanner/presentation/scanner_recognition_result_card.dart';
import 'package:expiro/features/scanner/presentation/scanner_recognition_support.dart';
import 'package:expiro/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides live multi-frame capture and presents confidence-aware expiry recovery results.
class ScannerScreen extends ConsumerStatefulWidget {
  /// Creates the scanner entry screen.
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with WidgetsBindingObserver {
  MultiFrameCameraCaptureController? _camera;
  RecognitionResult? _recognitionResult;
  AppPermissionStatus _cameraPermission = AppPermissionStatus.unknown;
  String? _errorMessage;
  bool _isBusy = false;
  bool _isSaving = false;
  bool _isRequestingCamera = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshCameraPermission(openWhenGranted: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final MultiFrameCameraCaptureController? camera = _camera;
    if (camera != null) unawaited(camera.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshCameraPermission(openWhenGranted: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppNavigationScaffold(
      title: 'Expiro',
      section: AppNavigationSection.scanner,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Recover expiry dates',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Scan the package and capture seven label frames for fusion.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          ScannerCameraAccessSection(
            camera: _camera,
            permission: _cameraPermission,
            errorMessage: _errorMessage,
            isRequesting: _isRequestingCamera,
            onRequest: _requestCamera,
            onOpenSettings: _openCameraSettings,
            onRetry: _openCamera,
          ),
          if (_recognitionResult != null) ...<Widget>[
            ScannerRecognitionResultCard(
              result: _recognitionResult!,
              isSaving: _isSaving,
              onConfirmAndSave: _confirmAndSave,
            ),
            const SizedBox(height: 16),
          ],
          FilledButton.icon(
            onPressed: _camera == null || _isBusy ? null : _captureAndRecognize,
            icon: _isBusy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.document_scanner_outlined),
            label: Text(_isBusy ? 'Recovering expiry...' : 'Capture 7 frames'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => const InventoryRoute().go(context),
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('View inventory'),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshCameraPermission({required bool openWhenGranted}) async {
    final AppPermissionStatus status = await ref
        .read(appPermissionGatewayProvider)
        .cameraStatus();
    if (!mounted) return;
    setState(() => _cameraPermission = status);
    if (openWhenGranted &&
        status == AppPermissionStatus.granted &&
        _camera == null) {
      await _openCamera();
    }
  }

  Future<void> _requestCamera() async {
    if (_isRequestingCamera) {
      return;
    }
    setState(() {
      _isRequestingCamera = true;
      _errorMessage = null;
    });
    final AppPermissionStatus status = await ref
        .read(appPermissionGatewayProvider)
        .requestCamera();
    if (!mounted) return;
    setState(() {
      _cameraPermission = status;
      _isRequestingCamera = false;
    });
    if (status == AppPermissionStatus.granted) {
      await _openCamera();
    }
  }

  Future<void> _openCameraSettings() async {
    final bool opened = await ref
        .read(appPermissionGatewayProvider)
        .openSettings();
    if (!mounted || opened) return;
    setState(
      () => _errorMessage =
          'Android settings could not be opened from this device.',
    );
  }

  Future<void> _openCamera() async {
    if (_camera != null || _isRequestingCamera) {
      return;
    }
    setState(() {
      _isRequestingCamera = true;
      _errorMessage = null;
    });
    final Result<MultiFrameCameraCaptureController, RecognitionFailure> result =
        await MultiFrameCameraCaptureController.open();
    if (!mounted) {
      result.fold(
        onSuccess: (MultiFrameCameraCaptureController controller) {
          unawaited(controller.dispose());
        },
        onFailure: (RecognitionFailure _) => null,
      );
      return;
    }
    result.fold(
      onSuccess: (MultiFrameCameraCaptureController controller) {
        setState(() {
          _camera = controller;
          _errorMessage = null;
          _isRequestingCamera = false;
        });
      },
      onFailure: (RecognitionFailure failure) {
        _recordFailure(failure);
        setState(() {
          _errorMessage = failure.message;
          _isRequestingCamera = false;
        });
      },
    );
  }

  Future<void> _captureAndRecognize() async {
    final MultiFrameCameraCaptureController? camera = _camera;
    if (camera == null) {
      return;
    }
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    final workflow = await ref.read(scannerRecognitionWorkflowProvider.future);
    final Result<RecognitionResult, RecognitionFailure> recognized =
        await ScannerBurstRecognizer.recognize(
          camera: camera,
          workflow: workflow,
          preferences: ref.read(recognitionPreferencesProvider),
        );
    if (!mounted) return;
    recognized.fold(
      onSuccess: (RecognitionResult result) {
        setState(() {
          _recognitionResult = result;
          _isBusy = false;
        });
        unawaited(
          ScannerRecognitionSupport.announce(
            result: result,
            service: ref.read(accessibilityServiceProvider),
            settings: ref.read(userSettingsControllerProvider),
          ),
        );
      },
      onFailure: (RecognitionFailure failure) {
        _recordFailure(failure);
        setState(() {
          _errorMessage = failure.message;
          _isBusy = false;
        });
      },
    );
  }

  Future<void> _confirmAndSave() async {
    final RecognitionResult? recognition = _recognitionResult;
    if (recognition == null) {
      return;
    }
    final DateTime? expiry =
        await ScannerRecognitionSupport.chooseConfirmedDate(
          context: context,
          recognition: recognition,
        );
    if (expiry == null || !mounted) {
      return;
    }
    setState(() => _isSaving = true);
    final ScanConfirmationCoordinator coordinator = await ref.read(
      scannerConfirmationCoordinatorProvider.future,
    );
    final Result<ScanConfirmationOutcome, Failure> outcome = await coordinator
        .confirm(
          recognition: recognition,
          confirmedExpiryDate: expiry,
          now: DateTime.now(),
          notificationsEnabled: ref
              .read(userSettingsControllerProvider)
              .notificationsEnabled,
        );
    if (!mounted) return;
    setState(() => _isSaving = false);
    final String message = outcome.fold(
      onSuccess: (ScanConfirmationOutcome summary) {
        final Failure? reminderFailure = summary.reminderFailure;
        if (reminderFailure != null) {
          _recordFailure(reminderFailure);
        }
        return ScannerConfirmationMessage.from(summary);
      },
      onFailure: (Failure failure) {
        _recordFailure(failure);
        return failure.message;
      },
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _recordFailure(Failure failure) {
    ref.read(failureRecorderProvider).record(failure);
  }
}
