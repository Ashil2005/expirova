import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/di/network_providers.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/gateways/fastapi_feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/data/local/drift_feedback_local_data_source.dart';
import 'package:expiro/features/feedback/data/repositories/drift_feedback_repository.dart';
import 'package:expiro/features/feedback/data/services/feedback_queue_service.dart';
import 'package:expiro/features/feedback/domain/feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies the durable local correction queue after the database is initialized.
final FutureProvider<FeedbackRepository> feedbackRepositoryProvider =
    FutureProvider<FeedbackRepository>((Ref ref) async {
      return DriftFeedbackRepository(
        DriftFeedbackLocalDataSource(
          await ref.watch(appDatabaseProvider.future),
        ),
      );
    });

/// Supplies the documented FastAPI upload adapter behind a feature-owned contract.
final FutureProvider<FeedbackUploadGateway> feedbackUploadGatewayProvider =
    FutureProvider<FeedbackUploadGateway>((Ref ref) async {
      final ApiClient apiClient = await ref.watch(apiClientProvider.future);
      return FastApiFeedbackUploadGateway(apiClient);
    });

/// Coordinates explicit feedback capture and later consented upload actions.
final FutureProvider<FeedbackQueueService> feedbackQueueServiceProvider =
    FutureProvider<FeedbackQueueService>((Ref ref) async {
      return FeedbackQueueService(
        repository: await ref.watch(feedbackRepositoryProvider.future),
        uploadGateway: await ref.watch(feedbackUploadGatewayProvider.future),
      );
    });

/// Streams queued and uploaded feedback records without converting storage errors to exceptions.
final StreamProvider<Result<List<TrainingFeedback>, StorageFailure>>
feedbackItemsProvider =
    StreamProvider<Result<List<TrainingFeedback>, StorageFailure>>((
      Ref ref,
    ) async* {
      final FeedbackRepository repository = await ref.watch(
        feedbackRepositoryProvider.future,
      );
      yield* repository.watchAll();
    });
