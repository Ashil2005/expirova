/// Describes the user-visible state of a runtime permission without plugin types.
enum AppPermissionStatus {
  /// The platform has granted the capability.
  granted,

  /// The app can request the capability again.
  denied,

  /// The capability must be changed from system settings.
  permanentlyDenied,

  /// The operating system or policy prevents access.
  restricted,

  /// The platform granted a limited form of access.
  limited,

  /// The platform granted a provisional form of access.
  provisional,

  /// The app could not determine the platform state safely.
  unknown,
}
