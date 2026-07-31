/// Identifies the packaging label most likely associated with a recovered date.
enum DateLabelKind {
  /// The date represents an expiry, use-by, or best-before value.
  expiry,

  /// The date represents manufacture, packing, or production.
  manufacture,

  /// The token is attached to a batch or lot marker and is not an expiry date.
  batchLot,

  /// OCR did not provide enough evidence to assign a label directly.
  unknown,
}
