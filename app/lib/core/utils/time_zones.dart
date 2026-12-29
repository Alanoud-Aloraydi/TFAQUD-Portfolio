import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const String defaultPatientZone = 'Asia/Riyadh';

void ensureTimeZones() {
  if (!tz.timeZoneDatabase.isInitialized) tz_data.initializeTimeZones();
}

Iterable<String> knownTimeZones() {
  ensureTimeZones();
  return tz.timeZoneDatabase.locations.keys;
}
