/// Inspects platform capability bridges without exposing plugins to diagnostic UI.
abstract interface class DeviceDiagnosticsGateway {
  /// Returns an observed camera count and configured preview resolution when access is granted.
  Future<String> inspectCamera();

  /// Returns whether the installed ML Kit barcode bridge can be created and closed safely.
  Future<String> inspectBarcodeRecognition();

  /// Returns whether the installed Latin ML Kit text bridge can be created and closed safely.
  Future<String> inspectTextRecognition();
}
