import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/services/feedback_queue_service.dart';
import 'package:expiro/features/feedback/domain/feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/reminders/data/services/reminder_coordinator.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';
import 'package:expiro/features/reminders/domain/reminder_repository.dart';
import 'package:expiro/features/scanner/data/services/scan_confirmation_coordinator.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockInventoryRepository extends Mock
    implements InventoryRepository {}

final class _MockFeedbackRepository extends Mock
    implements FeedbackRepository {}

final class _MockFeedbackUploadGateway extends Mock
    implements FeedbackUploadGateway {}

final class _MockReminderRepository extends Mock
    implements ReminderRepository {}

final class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late _MockInventoryRepository inventory;
  late _MockFeedbackRepository feedback;
  late _MockReminderRepository reminders;
  late _MockNotificationScheduler scheduler;
  late ScanConfirmationCoordinator coordinator;

  setUpAll(() {
    registerFallbackValue(_inventoryItem());
    registerFallbackValue(_feedback());
    registerFallbackValue(_reminder());
  });

  setUp(() {
    inventory = _MockInventoryRepository();
    feedback = _MockFeedbackRepository();
    reminders = _MockReminderRepository();
    scheduler = _MockNotificationScheduler();
    when(
      () => scheduler.requestPermission(),
    ).thenAnswer((_) async => const Success<bool, NotificationFailure>(true));
    coordinator = ScanConfirmationCoordinator(
      inventoryRepository: inventory,
      feedbackQueueService: FeedbackQueueService(
        repository: feedback,
        uploadGateway: _MockFeedbackUploadGateway(),
      ),
      reminderCoordinator: ReminderCoordinator(
        repository: reminders,
        scheduler: scheduler,
      ),
    );
  });

  test(
    'captures low-confidence confirmation, inventory, and a reminder',
    () async {
      when(
        () => feedback.save(any()),
      ).thenAnswer((_) async => const Success<void, StorageFailure>(null));
      when(
        () => inventory.save(any()),
      ).thenAnswer((_) async => const Success<void, StorageFailure>(null));
      when(
        () => reminders.save(any()),
      ).thenAnswer((_) async => const Success<void, StorageFailure>(null));
      when(
        () => scheduler.schedule(any()),
      ).thenAnswer((_) async => const Success<void, NotificationFailure>(null));

      final result = await coordinator.confirm(
        recognition: _recognition(confirmationThreshold: 0.99),
        confirmedExpiryDate: DateTime.utc(2027, 9, 1),
        now: DateTime.utc(2026, 7, 31),
        notificationsEnabled: true,
      );

      expect(
        result.fold(
          onSuccess: (ScanConfirmationOutcome value) => value.feedbackCaptured,
          onFailure: (_) => false,
        ),
        isTrue,
      );
      expect(
        result.fold(
          onSuccess: (ScanConfirmationOutcome value) => value.reminderScheduled,
          onFailure: (_) => false,
        ),
        isTrue,
      );
      verify(() => feedback.save(any())).called(1);
      verify(() => inventory.save(any())).called(1);
    },
  );

  test(
    'returns typed errors when feedback capture or inventory persistence fails',
    () async {
      when(() => feedback.save(any())).thenAnswer(
        (_) async => const FailureResult<void, StorageFailure>(
          StorageFailure(message: 'Queue full', code: 'queue_full'),
        ),
      );
      final feedbackFailed = await coordinator.confirm(
        recognition: _recognition(confirmationThreshold: 0.99),
        confirmedExpiryDate: DateTime.utc(2027, 9, 1),
        now: DateTime.utc(2026, 7, 31),
        notificationsEnabled: false,
      );
      expect(
        feedbackFailed.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'scan_feedback_capture_failed',
      );

      when(() => inventory.save(any())).thenAnswer(
        (_) async => const FailureResult<void, StorageFailure>(
          StorageFailure(message: 'Disk full', code: 'disk_full'),
        ),
      );
      final inventoryFailed = await coordinator.confirm(
        recognition: _recognition(confirmationThreshold: 0.2),
        confirmedExpiryDate: DateTime.utc(2027, 9, 1),
        now: DateTime.utc(2026, 7, 31),
        notificationsEnabled: false,
      );
      expect(
        inventoryFailed.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'disk_full',
      );
    },
  );
}

RecognitionResult _recognition({required double confirmationThreshold}) {
  const String rawText = 'EXP 31/08/2027';
  return RecognitionResult(
    barcode: '8901234567890',
    rawText: rawText,
    validation: DateValidationEngine().validate(
      DateValidationRequest(
        recognizedText: rawText,
        referenceDate: DateTime.utc(2026, 7, 31),
        ocrConfidence: 0.7,
        confirmationThreshold: confirmationThreshold,
      ),
    ),
    source: RecognitionSource.fake,
    confidence: 0.7,
  );
}

InventoryItem _inventoryItem() {
  return InventoryItem(
    id: 'inventory-fallback',
    barcode: '8901234567890',
    productName: 'Fallback product',
    expiryAt: DateTime.utc(2027, 8, 31),
    quantity: 1,
    confidence: 0.7,
    requiresConfirmation: false,
    source: InventorySource.mobileScan,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}

TrainingFeedback _feedback() {
  return TrainingFeedback(
    id: 'feedback-fallback',
    rawText: 'EXP 31/08/2027',
    confirmedExpiryDate: DateTime.utc(2027, 8, 31),
    confidence: 0.7,
    status: FeedbackUploadStatus.queued,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}

ExpiryReminder _reminder() {
  return ExpiryReminder(
    id: 'reminder-fallback',
    inventoryItemId: 'inventory-fallback',
    productName: 'Fallback product',
    expiryAt: DateTime.utc(2027, 8, 31),
    remindAt: DateTime.utc(2027, 8, 24),
    isActive: true,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
