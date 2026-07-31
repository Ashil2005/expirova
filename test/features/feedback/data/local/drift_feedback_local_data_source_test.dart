import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/feedback/data/local/drift_feedback_local_data_source.dart';
import 'package:expiro/features/feedback/data/repositories/drift_feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftFeedbackLocalDataSource source;
  late DriftFeedbackRepository repository;

  setUp(() async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await database.initialize();
    source = DriftFeedbackLocalDataSource(database);
    repository = DriftFeedbackRepository(source);
  });

  tearDown(() => database.dispose());

  test(
    'stores anonymized evidence, filters queued records, and updates status',
    () async {
      final TrainingFeedback feedback = _feedback();
      final StreamIterator<List<TrainingFeedback>> iterator = StreamIterator(
        source.watchAll(),
      );
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current, isEmpty);

      final Future<bool> changed = iterator.moveNext();
      await Future<void>.delayed(Duration.zero);
      await source.upsert(feedback);

      expect(await changed, isTrue);
      expect((await source.fetchAll()).single.rawText, 'EXP 31/08/2027');
      expect(
        (await source.fetchQueued()).single.status,
        FeedbackUploadStatus.queued,
      );

      await source.updateStatus(
        id: feedback.id,
        status: FeedbackUploadStatus.uploaded,
        updatedAt: DateTime.utc(2026, 8, 1),
      );
      await source.updateStatus(
        id: 'missing',
        status: FeedbackUploadStatus.uploaded,
        updatedAt: DateTime.utc(2026, 8, 1),
      );

      expect(
        (await source.fetchAll()).single.status,
        FeedbackUploadStatus.uploaded,
      );
      await iterator.cancel();
    },
  );

  test(
    'exposes successful persistence operations through the repository contract',
    () async {
      final TrainingFeedback feedback = _feedback();

      expect(
        (await repository.save(
          feedback,
        )).fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(
        (await repository.readQueued()).fold(
          onSuccess: (_) => true,
          onFailure: (_) => false,
        ),
        isTrue,
      );
      expect(
        (await repository.updateStatus(
          id: feedback.id,
          status: FeedbackUploadStatus.uploaded,
          updatedAt: DateTime.utc(2026, 8, 1),
        )).fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(
        (await repository.watchAll().first).fold(
          onSuccess: (_) => true,
          onFailure: (_) => false,
        ),
        isTrue,
      );
    },
  );
}

TrainingFeedback _feedback() {
  return TrainingFeedback(
    id: 'feedback-1',
    rawText: 'EXP 31/08/2027',
    suggestedExpiryDate: DateTime.utc(2027, 8, 30),
    confirmedExpiryDate: DateTime.utc(2027, 8, 31),
    barcode: '8901234567890',
    confidence: 0.61,
    status: FeedbackUploadStatus.queued,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
