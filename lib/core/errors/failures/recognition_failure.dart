part of '../failure.dart';

/// Represents a capture, OCR, or recognition operation that produced no usable result.
final class RecognitionFailure extends Failure {
  /// Creates a recognition failure.
  const RecognitionFailure({required super.message, super.code});
}
