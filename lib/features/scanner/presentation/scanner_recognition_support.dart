import 'package:expiro/features/accessibility/domain/accessibility_announcement.dart';
import 'package:expiro/features/accessibility/domain/accessibility_service.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
import 'package:flutter/material.dart';

/// Contains presentation-only date confirmation and accessible result narration shared by scanner actions.
final class ScannerRecognitionSupport {
  /// Prevents instantiation because scanner presentation helpers carry no state.
  const ScannerRecognitionSupport._();

  /// Opens a bounded date picker only when the recovered value needs human confirmation.
  static Future<DateTime?> chooseConfirmedDate({
    required BuildContext context,
    required RecognitionResult recognition,
  }) {
    if (!recognition.requiresConfirmation && recognition.expiryDate != null) {
      return Future<DateTime?>.value(recognition.expiryDate);
    }
    final DateTime now = DateTime.now();
    final DateTime suggested = recognition.expiryDate?.toLocal() ?? now;
    final DateTime initial = suggested.isBefore(DateTime(now.year - 1))
        ? now
        : suggested.isAfter(DateTime(now.year + 30))
        ? now
        : suggested;
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 30),
      helpText: 'Confirm expiry date',
    );
  }

  /// Announces a recovery outcome because nonvisual confirmation must include date and confidence.
  static Future<void> announce({
    required RecognitionResult result,
    required AccessibilityService service,
    required UserSettings settings,
  }) {
    final String date = result.expiryDate == null
        ? 'No expiry date was recovered. Please confirm a date manually.'
        : 'Expiry recovered: ${_dateLabel(result.expiryDate!)}. '
              'Confidence ${(result.confidence * 100).round()} percent.';
    return service.announce(
      announcement: AccessibilityAnnouncement(
        message: date,
        isSuccess: result.expiryDate != null,
      ),
      textToSpeechEnabled: settings.textToSpeechEnabled,
      hapticFeedbackEnabled: settings.hapticFeedbackEnabled,
    );
  }

  static String _dateLabel(DateTime value) {
    final DateTime local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')} '
        '${_monthName(local.month)} ${local.year}';
  }

  static String _monthName(int month) {
    const List<String> months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
