import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/services/feedback_queue_service.dart';
import 'package:expiro/features/feedback/domain/feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class MockFeedbackRepository extends Mock implements FeedbackRepository {}

final class MockFeedbackUploadGateway extends Mock
    implements FeedbackUploadGateway {}

void main() {
  late MockFeedbackRepository repository;
  late MockFeedbackUploadGateway gateway;
  late FeedbackQueueService service;
  final DateTime now = DateTime.utc(2026, 7, 31, 10);

  setUpAll(() {
    registerFallbackValue(
      TrainingFeedback(
        id: 'fallback',
        rawText: '',
        confirmedExpiryDate: DateTime.utc(2027),
        confidence: 0,
        status: FeedbackUploadStatus.queued,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );
  });
  setUp(() {
    repository = MockFeedbackRepository();
    gateway = MockFeedbackUploadGateway();
    service = FeedbackQueueService(
      repository: repository,
      uploadGateway: gateway,
    );
  });

  test(
    'captures low-confidence correction evidence locally before upload',
    () async {
      when(() => repository.save(any())).thenAnswer(
        (Invocation _) async => const Success<void, StorageFailure>(null),
      );

      final Result<TrainingFeedback, Failure> result = await service.capture(
        rawText: 'EXP JUL2027',
        confirmedExpiryDate: DateTime.utc(2027, 7, 1),
        confidence: 0.61,
        now: now,
        barcode: '8901234567890',
      );

      expect(
        result.fold(
          onSuccess: (TrainingFeedback value) => value.status,
          onFailure: (Failure _) => null,
        ),
        FeedbackUploadStatus.queued,
      );
      verify(() => repository.save(any())).called(1);
    },
  );

  test(
    'marks accepted feedback uploaded and reports a batch summary',
    () async {
      final TrainingFeedback feedback = TrainingFeedback(
        id: 'feedback-1',
        rawText: 'EXP 31/08/2027',
        confirmedExpiryDate: DateTime.utc(2027, 8, 31),
        confidence: 0.73,
        status: FeedbackUploadStatus.queued,
        createdAt: now,
        updatedAt: now,
      );
      when(() => repository.readQueued()).thenAnswer(
        (Invocation _) async => Success<List<TrainingFeedback>, StorageFailure>(
          <TrainingFeedback>[feedback],
        ),
      );
      when(() => gateway.upload(feedback)).thenAnswer(
        (Invocation _) async => const Success<void, NetworkFailure>(null),
      );
      when(
        () => repository.updateStatus(
          id: feedback.id,
          status: FeedbackUploadStatus.uploaded,
          updatedAt: now,
        ),
      ).thenAnswer(
        (Invocation _) async => const Success<void, StorageFailure>(null),
      );

      final Result<FeedbackFlushSummary, Failure> result = await service.flush(
        now,
      );

      expect(
        result.fold(
          onSuccess: (FeedbackFlushSummary value) => value.uploadedCount,
          onFailure: (Failure _) => -1,
        ),
        1,
      );
      verify(
        () => repository.updateStatus(
          id: feedback.id,
          status: FeedbackUploadStatus.uploaded,
          updatedAt: now,
        ),
      ).called(1);
    },
  );
}
