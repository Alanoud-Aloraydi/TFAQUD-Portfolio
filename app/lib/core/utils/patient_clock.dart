import 'package:app/core/utils/schedule_day.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:equatable/equatable.dart';
import 'package:timezone/timezone.dart' as tz;

class PatientClock extends Equatable {
  PatientClock(String zone, {DateTime Function()? clock})
    : location = _location(zone),
      _clock = clock ?? DateTime.now;

  final tz.Location location;
  final DateTime Function() _clock;

  String get zone => location.name;

  DateTime now() => wallTime(_clock());

  DateTime wallTime(DateTime instant) {
    final tz.TZDateTime local = tz.TZDateTime.from(instant, location);
    return DateTime.utc(
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
    );
  }

  DateTime today([DateTime? instant]) =>
      scheduleDay(wallTime(instant ?? _clock()));

  DateTime momentOf(DateTime day, String time) {
    final List<String> parts = time.split(':');
    return tz.TZDateTime(
      location,
      day.year,
      day.month,
      day.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    ).toUtc();
  }

  static tz.Location _location(String zone) {
    ensureTimeZones();
    try {
      return tz.getLocation(zone);
    } on tz.LocationNotFoundException {
      return tz.getLocation(defaultPatientZone);
    }
  }

  @override
  List<Object?> get props => [zone];
}
