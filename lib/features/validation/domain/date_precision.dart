/// Captures whether OCR recovered a full calendar day or only an expiry month.
enum DatePrecision {
  /// The date includes a verified day, month, and year.
  day,

  /// The date includes a verified month and year but no day.
  month,
}
