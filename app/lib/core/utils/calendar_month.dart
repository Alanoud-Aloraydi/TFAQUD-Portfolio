import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/utils/hijri/hijri_date.dart';
import 'package:equatable/equatable.dart';

class CalendarMonth extends Equatable {
  const CalendarMonth._(
    this.calendar,
    this.year,
    this.month,
    this.first,
    this.days,
  );

  factory CalendarMonth.of(DateTime date, DateCalendar calendar) {
    final HijriDate? h = calendar == DateCalendar.hijri
        ? HijriDate.of(date)
        : null;
    if (h != null) {
      final DateTime first = DateTime(
        date.year,
        date.month,
        date.day - h.day + 1,
      );
      return CalendarMonth._(
        calendar,
        h.year,
        h.month,
        first,
        HijriDate.monthLength(h.year, h.month)!,
      );
    }
    return CalendarMonth._(
      DateCalendar.gregorian,
      date.year,
      date.month,
      DateTime(date.year, date.month),
      DateTime(date.year, date.month + 1, 0).day,
    );
  }

  final DateCalendar calendar;
  final int year;
  final int month;
  final DateTime first;
  final int days;

  DateTime get last => dayAt(days);

  DateTime dayAt(int number) =>
      DateTime(first.year, first.month, first.day + number - 1);

  int? numberOf(DateTime date) {
    final int number =
        DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime.utc(first.year, first.month, first.day)).inDays +
        1;
    return number >= 1 && number <= days ? number : null;
  }

  bool holds(DateTime date) => numberOf(date) != null;

  CalendarMonth shift(int offset) {
    CalendarMonth month = this;
    for (int i = 0; i < offset.abs(); i++) {
      month = CalendarMonth.of(
        offset > 0 ? month.dayAt(month.days + 1) : month.dayAt(0),
        calendar,
      );
    }
    return month;
  }

  bool isAfter(CalendarMonth other) => first.isAfter(other.first);

  @override
  List<Object?> get props => [calendar, year, month];
}
