import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/services/feedback_queue_service.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/reminders/data/services/reminder_coordinator.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';

/// Summarizes one confirmed scan without hiding notification-permission outcomes.
final class ScanConfirmationOutcome {
  /// Creates an immutable record of inventory, feedback, and reminder handling decisions.
  const ScanConfirmationOutcome({
    required this.item,
    required this.feedbackCaptured,
    required this.reminderScheduled,
    this.reminderFailure,
  });

  /// Supplies the locally authoritative inventory item created by the confirmation.
  final InventoryItem item;

  /// Indicates whether low-confidence user evidence entered the local feedback queue.
  final bool feedbackCaptured;

  /// Indicates whether a local expiry reminder was successfully created and scheduled.
  final bool reminderScheduled;

  /// Preserves a non-fatal notification failure after inventory has been saved safely.
  final Failure? reminderFailure;
}

/// Coordinates user confirmation with inventory, feedback, and reminder feature boundaries.
final class ScanConfirmationCoordinator {
  /// Creates a confirmation coordinator around explicit feature-owned dependencies.
  ScanConfirmationCoordinator({
    required InventoryRepository inventoryRepository,
    required FeedbackQueueService feedbackQueueService,
    required ReminderCoordinator reminderCoordinator,
  }) : _inventoryRepository = inventoryRepository,
       _feedbackQueueService = feedbackQueueService,
       _reminderCoordinator = reminderCoordinator;

  final InventoryRepository _inventoryRepository;
  final FeedbackQueueService _feedbackQueueService;
  final ReminderCoordinator _reminderCoordinator;

  /// Persists a confirmed scan and queues correction evidence whenever human review was required.
  Future<Result<ScanConfirmationOutcome, Failure>> confirm({
    required RecognitionResult recognition,
    required DateTime confirmedExpiryDate,
    required DateTime now,
    required bool notificationsEnabled,
  }) async {
    final DateTime timestamp = now.toUtc();
    final String barcode =
        recognition.barcode ?? 'unlabelled-${timestamp.microsecondsSinceEpoch}';
    final InventoryItem item = InventoryItem(
      id: 'inventory-${timestamp.microsecondsSinceEpoch}',
      barcode: barcode,
      productName: recognition.barcode == null
          ? 'Scanned product'
          : 'Product ${recognition.barcode}',
      expiryAt: confirmedExpiryDate,
      quantity: 1,
      confidence: recognition.confidence,
      requiresConfirmation: false,
      source: InventorySource.mobileScan,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
    final bool feedbackCaptured = await _captureFeedbackIfNeeded(
      recognition: recognition,
      confirmedExpiryDate: confirmedExpiryDate,
      now: timestamp,
    );
    if (recognition.requiresConfirmation && !feedbackCaptured) {
      return const FailureResult<ScanConfirmationOutcome, Failure>(
        StorageFailure(
          message: 'Your correction could not be safely queued for feedback.',
          code: 'scan_feedback_capture_failed',
        ),
      );
    }
    final Result<void, StorageFailure> saved = await _inventoryRepository.save(
      item,
    );
    final StorageFailure? saveFailure = saved.fold(
      onSuccess: (void _) => null,
      onFailure: (StorageFailure failure) => failure,
    );
    if (saveFailure != null) {
      return FailureResult<ScanConfirmationOutcome, Failure>(saveFailure);
    }
    bool reminderScheduled = false;
    Failure? reminderFailure;
    if (notificationsEnabled) {
      final Result<ExpiryReminder, Failure> reminder =
          await _reminderCoordinator.scheduleForInventoryItem(
            item: item,
            now: timestamp,
          );
      reminderScheduled = reminder.fold(
        onSuccess: (ExpiryReminder _) => true,
        onFailure: (Failure failure) {
          reminderFailure = failure;
          return false;
        },
      );
    }
    return Success<ScanConfirmationOutcome, Failure>(
      ScanConfirmationOutcome(
        item: item,
        feedbackCaptured: feedbackCaptured,
        reminderScheduled: reminderScheduled,
        reminderFailure: reminderFailure,
      ),
    );
  }

  Future<bool> _captureFeedbackIfNeeded({
    required RecognitionResult recognition,
    required DateTime confirmedExpiryDate,
    required DateTime now,
  }) async {
    if (!recognition.requiresConfirmation) {
      return false;
    }
    final Result<TrainingFeedback, Failure> captured =
        await _feedbackQueueService.capture(
          rawText: recognition.rawText,
          suggestedExpiryDate: recognition.expiryDate,
          confirmedExpiryDate: confirmedExpiryDate,
          barcode: recognition.barcode,
          confidence: recognition.confidence,
          now: now,
        );
    return captured.fold(
      onSuccess: (TrainingFeedback _) => true,
      onFailure: (Failure _) => false,
    );
  }
}
