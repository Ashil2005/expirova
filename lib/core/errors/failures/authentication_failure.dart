part of '../failure.dart';

/// Represents identity, token, or sign-in failures without exposing provider exceptions.
final class AuthenticationFailure extends Failure {
  /// Creates an authentication failure.
  const AuthenticationFailure({required super.message, super.code});
}
