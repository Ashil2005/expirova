import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:expiro/features/reminders/domain/reminder_schedule_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ReminderSchedulePolicy policy = const ReminderSchedulePolicy();
  final DateTime now = DateTime.utc(2026, 7, 31, 8);

  InventoryItem item(DateTime expiry) {
    return InventoryItem(
      id: 'item-1',
      barcode: '8901234567890',
      productName: 'Demo product',
      expiryAt: expiry,
      quantity: 1,
      confidence: 0.9,
      requiresConfirmation: false,
      source: InventorySource.mobileScan,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('creates a deduplicable seven-day morning reminder', () {
    final reminder = policy.createFor(
      item: item(DateTime.utc(2026, 8, 31)),
      now: now,
    );

    expect(reminder.id, 'expiry-reminder-item-1');
    expect(reminder.remindAt.toLocal(), DateTime(2026, 8, 24, 9));
    expect(reminder.effectiveReminderAt, reminder.remindAt);
  });

  test('moves a stale reminder into the near future', () {
    final reminder = policy.createFor(
      item: item(DateTime.utc(2026, 8, 2)),
      now: now,
    );

    expect(reminder.remindAt, now.add(const Duration(minutes: 5)));
  });
}
