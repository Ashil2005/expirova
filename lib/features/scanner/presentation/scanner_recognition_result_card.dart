import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:flutter/material.dart';

/// Presents a recovered date with calibrated confidence and confirmation status.
class ScannerRecognitionResultCard extends StatelessWidget {
  /// Creates a result card around one explainable recognition outcome.
  const ScannerRecognitionResultCard({super.key, required this.result});

  /// Supplies the unified result from local or cloud recognition.
  final RecognitionResult result;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String date = result.expiryDate == null
        ? 'No expiry recovered'
        : _dateLabel(result.expiryDate!);
    final int percent = (result.confidence * 100).round();
    final String source = result.source.name;
    return Card(
      color: result.requiresConfirmation
          ? colorScheme.tertiaryContainer
          : colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(date, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              '$percent% confidence - $source',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              result.requiresConfirmation
                  ? 'Please confirm this date before it is added to inventory.'
                  : 'Validated expiry ready to add to inventory.',
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime value) {
    final String day = value.day.toString().padLeft(2, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String year = value.year.toString();
    return '$day/$month/$year';
  }
}
