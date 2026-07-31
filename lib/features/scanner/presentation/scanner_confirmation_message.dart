import 'package:expiro/features/scanner/data/services/scan_confirmation_coordinator.dart';

/// Maps non-fatal confirmation side effects into one concise acknowledgement for aisle use.
final class ScannerConfirmationMessage {
  /// Prevents instantiation because acknowledgement copy is derived entirely from an outcome.
  const ScannerConfirmationMessage._();

  /// Describes durable inventory success without hiding the reminder result.
  static String from(ScanConfirmationOutcome outcome) {
    final String inventoryMessage = outcome.feedbackCaptured
        ? 'Added to inventory and queued anonymized correction feedback.'
        : 'Added to inventory.';
    if (outcome.reminderScheduled) {
      return '$inventoryMessage An expiry reminder is scheduled.';
    }
    final String? reminderMessage = outcome.reminderFailure?.message;
    return reminderMessage == null
        ? inventoryMessage
        : '$inventoryMessage $reminderMessage';
  }
}
