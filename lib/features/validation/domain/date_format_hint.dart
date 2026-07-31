/// Describes a packaging template's expected representation of a product date.
enum DateFormatHint {
  /// Day followed by month and year, such as 31/07/2027.
  dayMonthYear,

  /// Month followed by day and year, such as 07/31/2027.
  monthDayYear,

  /// Year followed by month and day, such as 2027-07-31.
  yearMonthDay,

  /// A month and year only, such as 07-27.
  monthYear,

  /// A named month and year, such as JUL2027.
  textualMonthYear,

  /// A separator-free day/month/year date, such as 31072027.
  compactDayMonthYear,

  /// A separator-free year/month/day date, such as 20270731.
  compactYearMonthDay,

  /// A relative best-before period anchored to a manufacture date.
  bestBeforeMonthsFromManufacture,
}
