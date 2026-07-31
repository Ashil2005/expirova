import 'package:flutter_timezone/flutter_timezone.dart';

import 'time_zone_gateway.dart';

/// Uses the platform timezone plugin so scheduled reminders follow local daylight-saving rules.
final class FlutterTimeZoneGateway implements TimeZoneGateway {
  /// Reads the current device timezone identifier from the platform implementation.
  @override
  Future<String> getLocalTimeZoneIdentifier() async {
    return (await FlutterTimezone.getLocalTimezone()).identifier;
  }
}
