part of 'app_database.dart';

/// Adds paired scan-station and batch-result persistence to [AppDatabase].
extension AppDatabaseStationOperations on AppDatabase {
  /// Reads paired stations ordered by the most recently updated status.
  Future<List<Map<String, Object?>>> readStationRows() {
    return _connection.runSelect(
      'SELECT * FROM $_stationTable ORDER BY updated_at DESC',
      const <Object?>[],
    );
  }

  /// Saves a user-paired station or a fresh status update.
  Future<void> upsertStationRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_stationTable (
        id, display_name, endpoint, mac_address, status, last_seen_at,
        paired_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        display_name = excluded.display_name,
        endpoint = excluded.endpoint,
        mac_address = excluded.mac_address,
        status = excluded.status,
        last_seen_at = excluded.last_seen_at,
        updated_at = excluded.updated_at
    ''',
      <Object?>[
        row['id'],
        row['display_name'],
        row['endpoint'],
        row['mac_address'],
        row['status'],
        row['last_seen_at'],
        row['paired_at'],
        row['updated_at'],
      ],
    );
    _stationChanges.add(null);
  }

  /// Reads recent fixed-station recovery results for a selected station.
  Future<List<Map<String, Object?>>> readStationResultRows(String stationId) {
    return _connection.runSelect(
      '''
      SELECT * FROM $_stationResultTable
      WHERE station_id = ?
      ORDER BY received_at DESC
      LIMIT 50
    ''',
      <Object?>[stationId],
    );
  }

  /// Stores a received station batch result before optional cloud synchronization.
  Future<void> upsertStationResultRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_stationResultTable (
        id, station_id, barcode, product_name, expiry_at, confidence, received_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        barcode = excluded.barcode,
        product_name = excluded.product_name,
        expiry_at = excluded.expiry_at,
        confidence = excluded.confidence,
        received_at = excluded.received_at
    ''',
      <Object?>[
        row['id'],
        row['station_id'],
        row['barcode'],
        row['product_name'],
        row['expiry_at'],
        row['confidence'],
        row['received_at'],
      ],
    );
    _stationChanges.add(null);
  }

  Future<void> _createStationTables() async {
    await _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_stationTable (
        id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        endpoint TEXT NOT NULL,
        mac_address TEXT,
        status TEXT NOT NULL,
        last_seen_at INTEGER,
        paired_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_stationResultTable (
        id TEXT PRIMARY KEY,
        station_id TEXT NOT NULL,
        barcode TEXT,
        product_name TEXT NOT NULL,
        expiry_at INTEGER,
        confidence REAL NOT NULL,
        received_at INTEGER NOT NULL
      )
    ''');
  }
}
