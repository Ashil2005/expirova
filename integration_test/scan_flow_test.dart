import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/fake_network_connectivity.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/services/feedback_queue_service.dart';
import 'package:expiro/features/feedback/domain/feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';
import 'package:expiro/features/recognition/data/gateways/cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/gateways/fake_packaging_template_repository.dart';
import 'package:expiro/features/recognition/data/gateways/on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/services/dual_path_expiry_recognition_service.dart';
import 'package:expiro/features/recognition/data/services/scanner_recognition_workflow.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/reminders/data/services/fake_notification_scheduler.dart';
import 'package:expiro/features/reminders/data/services/reminder_coordinator.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/reminder_repository.dart';
import 'package:expiro/features/scanner/data/services/scan_confirmation_coordinator.dart';
import 'package:expiro/features/validation/domain/date_format_hint.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'weak scan escalates, is confirmed, and persists all local effects',
    (WidgetTester tester) async {
      final DateTime now = DateTime.utc(2026, 7, 31, 10);
      final FakeNetworkConnectivity connectivity = FakeNetworkConnectivity();
      final _RecognitionGateway onDevice = _RecognitionGateway(
        source: RecognitionSource.onDevice,
        confidence: 0.42,
        now: now,
      );
      final _RecognitionGateway cloud = _RecognitionGateway(
        source: RecognitionSource.cloud,
        confidence: 0.66,
        now: now,
      );
      final ScannerRecognitionWorkflow workflow = ScannerRecognitionWorkflow(
        recognitionService: DualPathExpiryRecognitionService(
          onDeviceGateway: onDevice,
          cloudGateway: cloud,
          connectivity: connectivity,
        ),
        templateRepository: const FakePackagingTemplateRepository(),
      );
      final _MemoryInventoryRepository inventory = _MemoryInventoryRepository();
      final _MemoryFeedbackRepository feedback = _MemoryFeedbackRepository();
      final _MemoryReminderRepository reminders = _MemoryReminderRepository();
      final FakeNotificationScheduler scheduler = FakeNotificationScheduler();
      final ScanConfirmationCoordinator confirmation =
          ScanConfirmationCoordinator(
            inventoryRepository: inventory,
            feedbackQueueService: FeedbackQueueService(
              repository: feedback,
              uploadGateway: const _SuccessfulFeedbackGateway(),
            ),
            reminderCoordinator: ReminderCoordinator(
              repository: reminders,
              scheduler: scheduler,
            ),
          );

      final Result<RecognitionResult, RecognitionFailure> recognition =
          await workflow.recognizeBurst(
            frames: _frames(now),
            preferences: RecognitionPreferences(
              mode: RecognitionMode.balanced,
              allowCloudProcessing: true,
              cloudEscalationThreshold: 0.75,
              confirmationThreshold: 0.99,
            ),
          );
      final RecognitionResult? result = recognition.fold(
        onSuccess: (RecognitionResult value) => value,
        onFailure: (RecognitionFailure _) => null,
      );

      expect(result, isNotNull);
      expect(result?.source, RecognitionSource.cloud);
      expect(result?.requiresConfirmation, isTrue);
      expect(onDevice.calls, 2);
      expect(cloud.calls, 2);

      final Result<ScanConfirmationOutcome, Failure> saved = await confirmation
          .confirm(
            recognition: result!,
            confirmedExpiryDate: DateTime.utc(2027, 9, 1),
            now: now,
            notificationsEnabled: true,
          );

      expect(
        saved.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(inventory.items.single.expiryAt, DateTime.utc(2027, 9, 1));
      expect(
        feedback.queued.single.confirmedExpiryDate,
        DateTime.utc(2027, 9, 1),
      );
      expect(scheduler.scheduled, hasLength(1));
      expect(reminders.active, hasLength(1));
      await connectivity.dispose();
      await tester.pump();
    },
  );
}

List<ScanFrame> _frames(DateTime now) {
  return List<ScanFrame>.generate(
    5,
    (int index) => ScanFrame(
      id: 'frame-$index',
      filePath: '/tmp/frame-$index.jpg',
      capturedAt: now.add(Duration(milliseconds: index * 50)),
      sharpness: 0.9,
      glare: 0.1,
    ),
  );
}

final class _RecognitionGateway
    implements OnDeviceRecognitionGateway, CloudRecognitionGateway {
  _RecognitionGateway({
    required this.source,
    required this.confidence,
    required this.now,
  });

  final RecognitionSource source;
  final double confidence;
  final DateTime now;
  int calls = 0;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    calls += 1;
    const String text = 'MFG 12/2025 EXP 31/08/2027 LOT B8O51';
    return Success<RecognitionResult, RecognitionFailure>(
      RecognitionResult(
        barcode: '8901234567890',
        rawText: text,
        validation: DateValidationEngine().validate(
          DateValidationRequest(
            recognizedText: text,
            referenceDate: now,
            ocrConfidence: confidence,
            confirmationThreshold: input.preferences.confirmationThreshold,
            expectedFormats:
                input.packagingTemplate?.expectedFormats ??
                const <DateFormatHint>[],
          ),
        ),
        source: source,
        confidence: confidence,
      ),
    );
  }
}

final class _MemoryInventoryRepository implements InventoryRepository {
  final List<InventoryItem> items = <InventoryItem>[];

  @override
  Future<Result<InventoryItem?, StorageFailure>> findByBarcode(
    String barcode,
  ) async {
    InventoryItem? found;
    for (final InventoryItem item in items) {
      if (item.barcode == barcode) {
        found = item;
        break;
      }
    }
    return Success<InventoryItem?, StorageFailure>(found);
  }

  @override
  Future<Result<void, StorageFailure>> remove({
    required String id,
    required DateTime deletedAt,
  }) async {
    items.removeWhere((InventoryItem item) => item.id == id);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Future<Result<void, StorageFailure>> save(InventoryItem item) async {
    items.add(item);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Stream<Result<List<InventoryItem>, StorageFailure>> watchAll() {
    return Stream<Result<List<InventoryItem>, StorageFailure>>.value(
      Success<List<InventoryItem>, StorageFailure>(items),
    );
  }
}

final class _MemoryFeedbackRepository implements FeedbackRepository {
  final List<TrainingFeedback> queued = <TrainingFeedback>[];

  @override
  Future<Result<List<TrainingFeedback>, StorageFailure>> readQueued() async {
    return Success<List<TrainingFeedback>, StorageFailure>(queued);
  }

  @override
  Future<Result<void, StorageFailure>> save(TrainingFeedback feedback) async {
    queued.add(feedback);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Future<Result<void, StorageFailure>> updateStatus({
    required String id,
    required FeedbackUploadStatus status,
    required DateTime updatedAt,
  }) async {
    return const Success<void, StorageFailure>(null);
  }

  @override
  Stream<Result<List<TrainingFeedback>, StorageFailure>> watchAll() {
    return Stream<Result<List<TrainingFeedback>, StorageFailure>>.value(
      Success<List<TrainingFeedback>, StorageFailure>(queued),
    );
  }
}

final class _MemoryReminderRepository implements ReminderRepository {
  final List<ExpiryReminder> active = <ExpiryReminder>[];

  @override
  Future<Result<void, StorageFailure>> deactivate({
    required String id,
    required DateTime updatedAt,
  }) async {
    active.removeWhere((ExpiryReminder reminder) => reminder.id == id);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Future<Result<List<ExpiryReminder>, StorageFailure>> readActive() async {
    return Success<List<ExpiryReminder>, StorageFailure>(active);
  }

  @override
  Future<Result<void, StorageFailure>> save(ExpiryReminder reminder) async {
    active.add(reminder);
    return const Success<void, StorageFailure>(null);
  }

  @override
  Stream<Result<List<ExpiryReminder>, StorageFailure>> watchActive() {
    return Stream<Result<List<ExpiryReminder>, StorageFailure>>.value(
      Success<List<ExpiryReminder>, StorageFailure>(active),
    );
  }
}

final class _SuccessfulFeedbackGateway implements FeedbackUploadGateway {
  const _SuccessfulFeedbackGateway();

  @override
  Future<Result<void, NetworkFailure>> upload(TrainingFeedback feedback) async {
    return const Success<void, NetworkFailure>(null);
  }
}
