import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/services/feedback_queue_service.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:expiro/features/feedback/presentation/feedback_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows anonymized correction evidence and allows the user to explicitly flush its upload queue.
class FeedbackScreen extends ConsumerWidget {
  /// Creates the correction-feedback queue screen.
  const FeedbackScreen({super.key});

  /// Renders only user-confirmed text and date evidence, never source packaging images.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Result<List<TrainingFeedback>, StorageFailure>> entries =
        ref.watch(feedbackItemsProvider);
    return AppNavigationScaffold(
      title: 'Feedback queue',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Improve future scans',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Only OCR text, the confirmed date, confidence, and optional barcode are queued. Images and account identity are excluded.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _flush(context, ref),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Upload queued feedback'),
          ),
          const SizedBox(height: 20),
          entries.when(
            data: (Result<List<TrainingFeedback>, StorageFailure> result) {
              return result.fold(
                onSuccess: (List<TrainingFeedback> values) => values.isEmpty
                    ? const _EmptyFeedbackState()
                    : Column(
                        children: values
                            .map(
                              (TrainingFeedback entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _FeedbackCard(entry: entry),
                              ),
                            )
                            .toList(growable: false),
                      ),
                onFailure: (StorageFailure failure) =>
                    _FeedbackFailure(message: failure.message),
              );
            },
            error: (Object error, StackTrace stackTrace) =>
                const _FeedbackFailure(
                  message: 'Feedback records could not be loaded.',
                ),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
    );
  }

  Future<void> _flush(BuildContext context, WidgetRef ref) async {
    final FeedbackQueueService service = await ref.read(
      feedbackQueueServiceProvider.future,
    );
    final Result<FeedbackFlushSummary, Failure> outcome = await service.flush(
      DateTime.now(),
    );
    if (!context.mounted) {
      return;
    }
    final String message = outcome.fold(
      onSuccess: (FeedbackFlushSummary summary) => summary.uploadedCount == 0
          ? 'There are no queued corrections to upload.'
          : '${summary.uploadedCount} correction(s) uploaded.',
      onFailure: (Failure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EmptyFeedbackState extends StatelessWidget {
  const _EmptyFeedbackState();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Text('Confirmed low-confidence scan results will appear here.'),
      ),
    );
  }
}

class _FeedbackFailure extends StatelessWidget {
  const _FeedbackFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.entry});

  final TrainingFeedback entry;

  @override
  Widget build(BuildContext context) {
    final bool queued = entry.status == FeedbackUploadStatus.queued;
    final DateTime date = entry.confirmedExpiryDate.toLocal();
    final String dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Card(
      child: ListTile(
        leading: Icon(
          queued ? Icons.schedule_send_outlined : Icons.cloud_done_outlined,
        ),
        title: Text('Confirmed expiry: $dateLabel'),
        subtitle: Text(
          queued
              ? 'Queued locally - ${entry.rawText}'
              : 'Uploaded anonymously - ${entry.rawText}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(queued ? 'Queued' : 'Sent'),
      ),
    );
  }
}
