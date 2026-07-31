part of 'app_database.dart';

/// Adds locally authoritative inventory reads and mutations to [AppDatabase].
extension AppDatabaseInventoryOperations on AppDatabase {
  /// Reads every active inventory row in a stable expiry-first order.
  Future<List<Map<String, Object?>>> readInventoryRows() {
    return _connection.runSelect('''
      SELECT * FROM $_inventoryTable
      WHERE deleted_at IS NULL
      ORDER BY expiry_at ASC, updated_at DESC
    ''', const <Object?>[]);
  }

  /// Reads an active inventory record by barcode for duplicate-aware scan flows.
  Future<Map<String, Object?>?> readInventoryRowByBarcode(
    String barcode,
  ) async {
    final List<Map<String, Object?>> rows = await _connection.runSelect(
      '''
      SELECT * FROM $_inventoryTable
      WHERE barcode = ? AND deleted_at IS NULL
      ORDER BY updated_at DESC
      LIMIT 1
    ''',
      <Object?>[barcode],
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Inserts or replaces a locally authoritative inventory record.
  Future<void> upsertInventoryRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_inventoryTable (
        id, barcode, product_name, brand, batch_number, expiry_at, quantity,
        confidence, requires_confirmation, source, created_at, updated_at,
        deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
      ON CONFLICT(id) DO UPDATE SET
        barcode = excluded.barcode,
        product_name = excluded.product_name,
        brand = excluded.brand,
        batch_number = excluded.batch_number,
        expiry_at = excluded.expiry_at,
        quantity = excluded.quantity,
        confidence = excluded.confidence,
        requires_confirmation = excluded.requires_confirmation,
        source = excluded.source,
        updated_at = excluded.updated_at,
        deleted_at = NULL
    ''',
      <Object?>[
        row['id'],
        row['barcode'],
        row['product_name'],
        row['brand'],
        row['batch_number'],
        row['expiry_at'],
        row['quantity'],
        row['confidence'],
        row['requires_confirmation'],
        row['source'],
        row['created_at'],
        row['updated_at'],
      ],
    );
    _inventoryChanges.add(null);
  }

  /// Soft-deletes an item so later sync can propagate the deletion safely.
  Future<void> softDeleteInventoryRow({
    required String id,
    required int deletedAt,
  }) async {
    await _connection.runUpdate(
      'UPDATE $_inventoryTable SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[deletedAt, deletedAt, id],
    );
    _inventoryChanges.add(null);
  }
}
