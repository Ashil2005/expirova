import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/iot/domain/station_batch_result.dart';
import 'package:expiro/features/iot/presentation/iot_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows recent batch recovery results already persisted from a paired station.
class StationBatchResults extends ConsumerWidget {
  /// Creates the batch-result list for one station.
  const StationBatchResults({super.key, required this.stationId});

  /// Identifies the station whose local batch history should be displayed.
  final String stationId;

  /// Renders local batch records so results remain visible if the station goes offline.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Result<List<StationBatchResult>, StorageFailure>> results =
        ref.watch(stationBatchResultsProvider(stationId));
    return results.when(
      data: (Result<List<StationBatchResult>, StorageFailure> result) {
        return result.fold(
          onSuccess: (List<StationBatchResult> values) {
            if (values.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('No batch results received yet.'),
              );
            }
            return Column(
              children: values.take(3).map(_resultTile).toList(growable: false),
            );
          },
          onFailure: (StorageFailure failure) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(failure.message),
          ),
        );
      },
      error: (Object error, StackTrace stackTrace) => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text('Recent batch results are unavailable.'),
      ),
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: LinearProgressIndicator(),
      ),
    );
  }

  Widget _resultTile(StationBatchResult result) {
    final String date = result.expiryDate == null
        ? 'No expiry recovered'
        : _dateLabel(result.expiryDate!);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.inventory_2_outlined),
      title: Text(result.productName),
      subtitle: Text(
        '$date - ${(result.confidence * 100).round()}% confidence',
      ),
    );
  }

  String _dateLabel(DateTime value) {
    final DateTime local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
}
