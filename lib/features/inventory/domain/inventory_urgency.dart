/// Categorizes inventory shelf-life for consistent list sorting and visual urgency.
enum InventoryUrgency {
  /// The product's expiry date is before today.
  expired,

  /// The product expires within one week.
  urgent,

  /// The product expires within one month.
  soon,

  /// The product has more than one month of shelf life remaining.
  fresh,
}
