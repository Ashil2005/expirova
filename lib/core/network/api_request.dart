/// Represents a package-free HTTP request at the application data boundary.
final class ApiRequest {
  /// Creates a request with a JSON-compatible body and optional offline deferral.
  const ApiRequest({
    required this.method,
    required this.path,
    this.headers = const <String, String>{},
    this.body,
    this.queueWhenOffline = false,
  });

  /// Stores the intended HTTP verb, such as GET, POST, PATCH, or DELETE.
  final String method;

  /// Stores a relative path resolved by the configured API base URL.
  final String path;

  /// Carries feature-specific non-secret headers for the outgoing request.
  final Map<String, String> headers;

  /// Carries a JSON-compatible body; binary payloads stay in dedicated upload clients.
  final Object? body;

  /// Permits durable retry only for idempotent or server-supported queued operations.
  final bool queueWhenOffline;
}
