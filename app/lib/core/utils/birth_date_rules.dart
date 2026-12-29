import 'dart:math' as math;

abstract class BirthDateRules {
  BirthDateRules._();

  static const int firstYear = 1900;

  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  static int lastMonth(int year, DateTime today) {
    return year == today.year ? today.month : 12;
  }

  static int lastDay(int year, int month, DateTime today) {
    final int days = daysInMonth(year, month);
    if (year == today.year && month == today.month) {
      return math.min(days, today.day);
    }
    return days;
  }

  static DateTime clamp(int year, int month, int day, DateTime today) {
    final int y = math.min(math.max(year, firstYear), today.year);
    final int m = math.min(math.max(month, 1), lastMonth(y, today));
    final int d = math.min(math.max(day, 1), lastDay(y, m, today));
    return DateTime(y, m, d);
  }

  static const int youngestAccountAge = 15;

  static DateTime yearsBefore(DateTime day, int years) {
    final DateTime back = DateTime(day.year - years, day.month, day.day);
    return back.month == day.month
        ? back
        : DateTime(day.year - years, day.month, 28);
  }

  static int ageOn(DateTime birth, DateTime today) {
    final bool beforeBirthday =
        today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day);
    return today.year - birth.year - (beforeBirthday ? 1 : 0);
  }

  static List<int> years(DateTime today) {
    return <int>[for (int y = today.year; y >= firstYear; y--) y];
  }

  static List<int> months(int year, DateTime today) {
    return <int>[for (int m = 1; m <= lastMonth(year, today); m++) m];
  }

  static List<int> days(int year, int month, DateTime today) {
    return <int>[for (int d = 1; d <= lastDay(year, month, today); d++) d];
  }
}
