import 'inventory_source.dart';
import 'inventory_urgency.dart';

/// Represents one locally authoritative product record after expiry recognition.
final class InventoryItem {
  /// Creates an immutable item with normalized UTC dates for reliable offline sorting.
  InventoryItem({
    required this.id,
    required this.barcode,
    required this.productName,
    required DateTime expiryAt,
    required this.quantity,
    required double confidence,
    required this.requiresConfirmation,
    required this.source,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.brand,
    this.batchNumber,
  }) : assert(id != ''),
       assert(barcode != ''),
       assert(productName != ''),
       assert(quantity >= 0),
       expiryAt = expiryAt.toUtc(),
       confidence = confidence.clamp(0.0, 1.0).toDouble(),
       createdAt = createdAt.toUtc(),
       updatedAt = updatedAt.toUtc();

  /// Identifies this record independently of barcode duplicates or future sync IDs.
  final String id;

  /// Stores the scanned product identifier used to recover packaging context.
  final String barcode;

  /// Stores the human-readable product name available for aisle use.
  final String productName;

  /// Stores an optional brand supplied by product context or user confirmation.
  final String? brand;

  /// Stores an optional batch number without treating it as an expiry date.
  final String? batchNumber;

  /// Stores the validated expiry instant normalized to UTC midnight when date-only.
  final DateTime expiryAt;

  /// Stores the number of equivalent packages represented by this record.
  final int quantity;

  /// Stores the calibrated recognition confidence selected for this record.
  final double confidence;

  /// Retains whether the user still needs to verify a weak recognition outcome.
  final bool requiresConfirmation;

  /// Captures which trusted intake path created the record.
  final InventorySource source;

  /// Stores local creation time for sync ordering and audit history.
  final DateTime createdAt;

  /// Stores local modification time for conflict-aware synchronization.
  final DateTime updatedAt;

  /// Categorizes urgency relative to a caller-provided clock for testable presentation.
  InventoryUrgency urgencyAt(DateTime now) {
    final DateTime today = _dateOnly(now.toUtc());
    final DateTime expiry = _dateOnly(expiryAt);
    final int remainingDays = expiry.difference(today).inDays;
    if (remainingDays < 0) {
      return InventoryUrgency.expired;
    }
    if (remainingDays < 7) {
      return InventoryUrgency.urgent;
    }
    if (remainingDays < 30) {
      return InventoryUrgency.soon;
    }
    return InventoryUrgency.fresh;
  }

  /// Returns a changed immutable record while preserving identity and audit metadata by default.
  InventoryItem copyWith({
    String? productName,
    String? brand,
    String? batchNumber,
    DateTime? expiryAt,
    int? quantity,
    double? confidence,
    bool? requiresConfirmation,
    InventorySource? source,
    DateTime? updatedAt,
  }) {
    return InventoryItem(
      id: id,
      barcode: barcode,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      batchNumber: batchNumber ?? this.batchNumber,
      expiryAt: expiryAt ?? this.expiryAt,
      quantity: quantity ?? this.quantity,
      confidence: confidence ?? this.confidence,
      requiresConfirmation: requiresConfirmation ?? this.requiresConfirmation,
      source: source ?? this.source,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is InventoryItem &&
        other.id == id &&
        other.barcode == barcode &&
        other.productName == productName &&
        other.brand == brand &&
        other.batchNumber == batchNumber &&
        other.expiryAt == expiryAt &&
        other.quantity == quantity &&
        other.confidence == confidence &&
        other.requiresConfirmation == requiresConfirmation &&
        other.source == source &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    barcode,
    productName,
    brand,
    batchNumber,
    expiryAt,
    quantity,
    confidence,
    requiresConfirmation,
    source,
    createdAt,
    updatedAt,
  );

  static DateTime _dateOnly(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}
