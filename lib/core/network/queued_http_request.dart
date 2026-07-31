import 'dart:convert';

/// Captures a JSON-compatible request until its remote side effect can be retried.
final class QueuedHttpRequest {
  /// Creates a durable request whose payload can be reconstructed without Dio types.
  const QueuedHttpRequest({
    required this.id,
    required this.method,
    required this.path,
    required this.headers,
    required this.bodyJson,
    required this.attemptCount,
    required this.nextAttemptAt,
    required this.createdAt,
    this.lastError,
  });

  /// Identifies the operation idempotently across restarts and retry attempts.
  final String id;

  /// Stores the uppercase HTTP verb selected by the original caller.
  final String method;

  /// Stores a relative API path so flavor base URLs remain configurable at replay.
  final String path;

  /// Stores non-sensitive request headers that are safe to replay.
  final Map<String, String> headers;

  /// Stores an optional JSON-encoded request body; binary uploads are not queued here.
  final String? bodyJson;

  /// Counts completed replay attempts for exponential-backoff scheduling.
  final int attemptCount;

  /// Defines when this item next becomes eligible for remote replay.
  final DateTime nextAttemptAt;

  /// Retains creation time for deterministic FIFO retry order and diagnostics.
  final DateTime createdAt;

  /// Stores a sanitized failure message without provider exception details.
  final String? lastError;

  /// Reconstructs a queued operation from the row format owned by AppDatabase.
  factory QueuedHttpRequest.fromDatabaseRow(Map<String, Object?> row) {
    final String headersJson = row['headers_json']! as String;
    final Map<String, dynamic> decodedHeaders =
        jsonDecode(headersJson) as Map<String, dynamic>;
    return QueuedHttpRequest(
      id: row['id']! as String,
      method: row['method']! as String,
      path: row['path']! as String,
      headers: decodedHeaders.map(
        (String key, dynamic value) =>
            MapEntry<String, String>(key, value as String),
      ),
      bodyJson: row['body_json'] as String?,
      attemptCount: row['attempt_count']! as int,
      nextAttemptAt: DateTime.fromMillisecondsSinceEpoch(
        row['next_attempt_at']! as int,
        isUtc: true,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
        isUtc: true,
      ),
      lastError: row['last_error'] as String?,
    );
  }

  /// Converts this operation into the isolated persistence row representation.
  Map<String, Object?> toDatabaseRow() {
    return <String, Object?>{
      'id': id,
      'method': method,
      'path': path,
      'headers_json': jsonEncode(headers),
      'body_json': bodyJson,
      'attempt_count': attemptCount,
      'next_attempt_at': nextAttemptAt.toUtc().millisecondsSinceEpoch,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch,
      'last_error': lastError,
    };
  }

  /// Decodes the stored JSON body only when it is needed for an HTTP replay.
  Object? decodeBody() => bodyJson == null ? null : jsonDecode(bodyJson!);

  /// Returns a new retry state without mutating the original immutable operation.
  QueuedHttpRequest copyWith({
    int? attemptCount,
    DateTime? nextAttemptAt,
    String? lastError,
  }) {
    return QueuedHttpRequest(
      id: id,
      method: method,
      path: path,
      headers: headers,
      bodyJson: bodyJson,
      attemptCount: attemptCount ?? this.attemptCount,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      createdAt: createdAt,
      lastError: lastError ?? this.lastError,
    );
  }
}
