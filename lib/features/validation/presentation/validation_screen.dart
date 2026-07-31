import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/features/validation/domain/date_candidate.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_report.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:expiro/features/validation/domain/validation_issue.dart';
import 'package:flutter/material.dart';

/// Provides an explainable workbench for testing the pure-Dart expiry validation engine.
class ValidationScreen extends StatefulWidget {
  /// Creates the validation workbench screen.
  const ValidationScreen({super.key});

  @override
  State<ValidationScreen> createState() => _ValidationScreenState();
}

class _ValidationScreenState extends State<ValidationScreen> {
  final TextEditingController _textController = TextEditingController(
    text: 'MFG 12/2025 EXP JUL2027 LOT B80S1',
  );
  DateValidationReport? _report;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppNavigationScaffold(
      title: 'Date validation',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Validation workbench',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Paste OCR text to inspect expiry versus MFG and batch decisions, correction evidence, and confidence.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'OCR text'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _validate,
            icon: const Icon(Icons.verified_outlined),
            label: const Text('Validate text'),
          ),
          if (_report != null) ...<Widget>[
            const SizedBox(height: 20),
            _ReportCard(report: _report!),
          ],
        ],
      ),
    );
  }

  void _validate() {
    setState(() {
      _report = DateValidationEngine().validate(
        DateValidationRequest(
          recognizedText: _textController.text,
          referenceDate: DateTime.now(),
        ),
      );
    });
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final DateValidationReport report;

  @override
  Widget build(BuildContext context) {
    final DateCandidate? primary = report.primaryExpiry;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              primary == null ? 'No expiry selected' : _dateLabel(primary.date),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Disposition: ${report.disposition.name} - ${(report.confidence * 100).round()}% confidence',
            ),
            const SizedBox(height: 12),
            ...report.issues.map(_issue),
            if (report.issues.isEmpty)
              const Text('No report-level validation issues were found.'),
          ],
        ),
      ),
    );
  }

  Widget _issue(ValidationIssue issue) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text('${issue.code.name}: ${issue.message}'),
    );
  }

  String _dateLabel(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
