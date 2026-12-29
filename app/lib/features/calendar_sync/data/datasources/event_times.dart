import 'package:app/core/utils/patient_clock.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

const Duration _ahead = Duration(days: 14);

/// A repeat ends two weeks ahead and is renewed while the app is used
DateTime untilOf(DateTime start, DateTime now) {
  final DateTime first = start.toUtc();
  final DateTime ahead = now.toUtc().add(_ahead);
  return first.isAfter(ahead) ? first : ahead;
}

DayOfWeek dayOfWeek(int weekday) => switch (weekday) {
  1 => DayOfWeek.monday,
  2 => DayOfWeek.tuesday,
  3 => DayOfWeek.wednesday,
  4 => DayOfWeek.thursday,
  5 => DayOfWeek.friday,
  6 => DayOfWeek.saturday,
  _ => DayOfWeek.sunday,
};

DateTime startOf(PatientClock clock, DateTime startsOn, DateTime now) {
  final DateTime first = clock.momentOf(startsOn, '00:00');
  return first.isAfter(now) ? first : now;
}

DateTime _nextOn(
  PatientClock clock,
  DateTime from,
  String time,
  int limit,
  bool Function(DateTime day) applies,
) {
  final DateTime first = clock.today(from);
  for (int i = 0; i < limit; i++) {
    final DateTime day = DateTime(first.year, first.month, first.day + i);
    final DateTime at = clock.momentOf(day, time);
    if (applies(day) && !at.isBefore(from)) return at.toLocal();
  }
  return clock.momentOf(first, time).toLocal();
}

DateTime nextMonthDay(
  PatientClock clock,
  DateTime from,
  String time,
  List<int> days,
) => _nextOn(clock, from, time, 62, (DateTime day) => days.contains(day.day));

DateTime nextIntervalDay(
  PatientClock clock,
  DateTime from,
  String time,
  DateTime startsOn,
  int every,
) {
  // Whole days counted on UTC so a clock change in between does not shift the count
  final DateTime start = DateTime.utc(
    startsOn.year,
    startsOn.month,
    startsOn.day,
  );
  return _nextOn(clock, from, time, every + 1, (DateTime day) {
    final int since = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(start).inDays;
    return since >= 0 && since % every == 0;
  });
}

DateTime nextWeekday(
  PatientClock clock,
  DateTime from,
  String time,
  List<int> weekdays,
) => _nextOn(
  clock,
  from,
  time,
  7,
  (DateTime day) => weekdays.contains(day.weekday),
);
