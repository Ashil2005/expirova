import 'dart:async';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/features/accessibility/domain/accessibility_announcement.dart';
import 'package:expiro/features/accessibility/domain/accessibility_service.dart';
import 'package:expiro/features/accessibility/presentation/accessibility_providers.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/recognition/presentation/recognition_providers.dart';
import 'package:expiro/features/scanner/data/services/scan_confirmation_coordinator.dart';
import 'package:expiro/features/scanner/presentation/multi_frame_camera_capture_controller.dart';
import 'package:expiro/features/scanner/presentation/scanner_camera_panel.dart';
import 'package:expiro/features/scanner/presentation/scanner_confirmation_providers.dart';
import 'package:expiro/features/scanner/presentation/scanner_recognition_result_card.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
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

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  MultiFrameCameraCaptureController? _camera;
  RecognitionResult? _recognitionResult;
  String? _errorMessage;
  bool _isBusy = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_openCamera());
  }

  @override
  void dispose() {
    final MultiFrameCameraCaptureController? camera = _camera;
    if (camera != null) {
      unawaited(camera.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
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
          ScannerCameraPanel(
            camera: _camera,
            errorMessage: _errorMessage,
            colorScheme: colorScheme,
          ),
          const SizedBox(height: 16),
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

  Future<void> _openCamera() async {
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
        });
      },
      onFailure: (RecognitionFailure failure) {
        setState(() {
          _errorMessage = failure.message;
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
    final Result<List<ScanFrame>, RecognitionFailure> captured = await camera
        .captureBurst();
    final Result<RecognitionResult, RecognitionFailure> recognized =
        await captured.fold(
          onSuccess: (List<ScanFrame> frames) async {
            final workflow = await ref.read(
              scannerRecognitionWorkflowProvider.future,
            );
            return workflow.recognizeBurst(
              frames: frames,
              preferences: ref.read(recognitionPreferencesProvider),
            );
          },
          onFailure: (RecognitionFailure failure) async {
            return FailureResult<RecognitionResult, RecognitionFailure>(
              failure,
            );
          },
        );
    if (!mounted) {
      return;
    }
    recognized.fold(
      onSuccess: (RecognitionResult result) {
        setState(() {
          _recognitionResult = result;
          _isBusy = false;
        });
        unawaited(_announceRecognition(result));
      },
      onFailure: (RecognitionFailure failure) {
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
    final DateTime? expiry = await _chooseConfirmedDate(recognition);
    if (expiry == null || !mounted) {
      return;
    }
    setState(() {
      _isSaving = true;
    });
    final UserSettings settings = ref.read(userSettingsControllerProvider);
    final ScanConfirmationCoordinator coordinator = await ref.read(
      scannerConfirmationCoordinatorProvider.future,
    );
    final Result<ScanConfirmationOutcome, Failure> outcome = await coordinator
        .confirm(
          recognition: recognition,
          confirmedExpiryDate: expiry,
          now: DateTime.now(),
          notificationsEnabled: settings.notificationsEnabled,
        );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSaving = false;
    });
    final String message = outcome.fold(
      onSuccess: (ScanConfirmationOutcome summary) {
        if (summary.feedbackCaptured) {
          return 'Added to inventory and queued anonymized correction feedback.';
        }
        return summary.reminderScheduled
            ? 'Added to inventory with an expiry reminder.'
            : 'Added to inventory.';
      },
      onFailure: (Failure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<DateTime?> _chooseConfirmedDate(RecognitionResult recognition) async {
    if (!recognition.requiresConfirmation && recognition.expiryDate != null) {
      return recognition.expiryDate;
    }
    final DateTime now = DateTime.now();
    final DateTime suggested = recognition.expiryDate?.toLocal() ?? now;
    final DateTime initial = suggested.isBefore(DateTime(now.year - 1))
        ? now
        : suggested.isAfter(DateTime(now.year + 30))
        ? now
        : suggested;
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 30),
      helpText: 'Confirm expiry date',
    );
  }

  Future<void> _announceRecognition(RecognitionResult result) async {
    final UserSettings settings = ref.read(userSettingsControllerProvider);
    final String date = result.expiryDate == null
        ? 'No expiry date was recovered. Please confirm a date manually.'
        : 'Expiry recovered: ${_dateLabel(result.expiryDate!)}. '
              'Confidence ${(result.confidence * 100).round()} percent.';
    final AccessibilityService service = ref.read(accessibilityServiceProvider);
    await service.announce(
      announcement: AccessibilityAnnouncement(
        message: date,
        isSuccess: result.expiryDate != null,
      ),
      textToSpeechEnabled: settings.textToSpeechEnabled,
      hapticFeedbackEnabled: settings.hapticFeedbackEnabled,
    );
  }

  String _dateLabel(DateTime value) {
    final DateTime local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')} '
        '${_monthName(local.month)} ${local.year}';
  }

  String _monthName(int month) {
    const List<String> months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
