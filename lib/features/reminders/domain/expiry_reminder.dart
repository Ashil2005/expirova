/// Represents one durable expiry reminder independently of a platform notification ID.
final class ExpiryReminder {
  /// Creates an immutable reminder with UTC instants for reliable offline reconciliation.
  ExpiryReminder({
    required this.id,
    required this.inventoryItemId,
    required this.productName,
    required DateTime expiryAt,
    required DateTime remindAt,
    required this.isActive,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? snoozedUntil,
  }) : expiryAt = expiryAt.toUtc(),
       remindAt = remindAt.toUtc(),
       snoozedUntil = snoozedUntil?.toUtc(),
       createdAt = createdAt.toUtc(),
       updatedAt = updatedAt.toUtc();

  /// Identifies this schedule independently of a platform-specific notification ID.
  final String id;

  /// Links the reminder to the locally authoritative inventory item.
  final String inventoryItemId;

  /// Stores the product label needed for an understandable notification.
  final String productName;

  /// Stores the validated item expiry date.
  final DateTime expiryAt;

  /// Stores the original chosen notification time before any user snooze.
  final DateTime remindAt;

  /// Stores an optional user-selected later notification time.
  final DateTime? snoozedUntil;

  /// Indicates whether this reminder should be considered during app-start rescheduling.
  final bool isActive;

  /// Stores when this locally owned schedule was created.
  final DateTime createdAt;

  /// Stores the latest user action for audit-friendly conflict handling.
  final DateTime updatedAt;

  /// Chooses the later snooze when present, preserving a user's intentional delay.
  DateTime get effectiveReminderAt => snoozedUntil ?? remindAt;

  /// Returns a modified immutable reminder after a snooze or lifecycle action.
  ExpiryReminder copyWith({
    DateTime? remindAt,
    DateTime? snoozedUntil,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return ExpiryReminder(
      id: id,
      inventoryItemId: inventoryItemId,
      productName: productName,
      expiryAt: expiryAt,
      remindAt: remindAt ?? this.remindAt,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
