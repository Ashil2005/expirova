/// Reads an IANA timezone identifier without forcing notification code to use a plugin.
abstract interface class TimeZoneGateway {
  /// Returns the device timezone identifier used to convert local reminder times safely.
  Future<String> getLocalTimeZoneIdentifier();
}
