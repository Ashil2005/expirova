import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';

/// Defines the exception-free remote boundary used by data repositories.
abstract interface class ApiClient {
  /// Sends a request and maps all transport failures into a typed result.
  Future<Result<ApiResponse, NetworkFailure>> send(ApiRequest request);
}
