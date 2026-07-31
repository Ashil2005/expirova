/// Represents a transport response without leaking Dio objects into repositories.
final class ApiResponse {
  /// Creates an immutable response with status, payload, and normalized headers.
  const ApiResponse({
    required this.statusCode,
    required this.data,
    required this.headers,
  });

  /// Stores the HTTP status code returned by the endpoint.
  final int statusCode;

  /// Stores the decoded response payload selected by the Dio transformer.
  final Object? data;

  /// Stores response headers as immutable-friendly plain string lists.
  final Map<String, List<String>> headers;
}
