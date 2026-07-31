import '../../inventory/domain/inventory_item.dart';
import 'expiry_reminder.dart';

/// Creates predictable reminder dates so policy can be tested apart from platform clocks.
final class ReminderSchedulePolicy {
  /// Creates a policy that warns seven days before expiry at a shopper-friendly morning time.
  const ReminderSchedulePolicy({
    this.daysBeforeExpiry = 7,
    this.hour = 9,
    this.minute = 0,
  });

  /// Selects the lead time for the initial alert.
  final int daysBeforeExpiry;

  /// Selects local clock hour for a non-intrusive notification.
  final int hour;

  /// Selects local clock minute for a non-intrusive notification.
  final int minute;

  /// Builds one deduplicable reminder and ensures it remains in the future.
  ExpiryReminder createFor({
    required InventoryItem item,
    required DateTime now,
  }) {
    final DateTime localExpiry = item.expiryAt.toLocal();
    final DateTime preferred = DateTime(
      localExpiry.year,
      localExpiry.month,
      localExpiry.day - daysBeforeExpiry,
      hour,
      minute,
    );
    final DateTime localNow = now.toLocal();
    final DateTime reminderTime = preferred.isAfter(localNow)
        ? preferred
        : localNow.add(const Duration(minutes: 5));
    final DateTime createdAt = now.toUtc();
    return ExpiryReminder(
      id: 'expiry-reminder-${item.id}',
      inventoryItemId: item.id,
      productName: item.productName,
      expiryAt: item.expiryAt,
      remindAt: reminderTime,
      isActive: true,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }
}
