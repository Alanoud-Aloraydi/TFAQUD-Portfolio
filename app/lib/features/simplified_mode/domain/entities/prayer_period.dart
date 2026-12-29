import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';

enum PrayerPeriod {
  beforeFajr,
  afterFajr,
  afterDhuhr,
  afterAsr,
  afterMaghrib,
  afterIsha,
}

PrayerPeriod prayerPeriodOf(String time, PrayerDay day) {
  final int minute = _minutes(time);
  PrayerPeriod result = PrayerPeriod.beforeFajr;
  for (int index = 0; index < Prayer.values.length; index++) {
    final String? prayerTime = day.times[Prayer.values[index]];
    if (prayerTime != null && minute >= _minutes(prayerTime)) {
      result = PrayerPeriod.values[index + 1];
    }
  }
  return result;
}

List<(PrayerPeriod?, List<TodayTask>)> groupByPeriod(
  List<TodayTask> tasks,
  PrayerDay? day,
) {
  final List<(PrayerPeriod?, List<TodayTask>)> groups =
      <(PrayerPeriod?, List<TodayTask>)>[];
  for (final TodayTask task in tasks) {
    final PrayerPeriod? period = day == null
        ? null
        : prayerPeriodOf(task.time, day);
    if (groups.isNotEmpty && groups.last.$1 == period) {
      groups.last.$2.add(task);
    } else {
      groups.add((period, <TodayTask>[task]));
    }
  }
  return groups;
}

int _minutes(String time) {
  final List<String> parts = time.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}
