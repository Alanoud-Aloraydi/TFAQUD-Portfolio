DateTime latestToday([DateTime? instant]) => scheduleDay(
  (instant ?? DateTime.now()).toUtc().add(const Duration(hours: 14)),
);

DateTime scheduleDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

DateTime wallClockAt(DateTime date, String time) {
  final parts = time.split(':');
  return DateTime.utc(
    date.year,
    date.month,
    date.day,
    int.parse(parts[0]),
    int.parse(parts[1]),
  );
}
