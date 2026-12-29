import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/utils/calendar_month.dart';
import 'package:app/core/utils/hijri/hijri_date.dart';
import 'package:app/core/widgets/calendar_scope.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

({int day, String month, int year}) calendarParts(
  BuildContext context,
  DateTime date, {
  DateCalendar? calendar,
}) {
  final bool hijri =
      (calendar ?? CalendarScope.of(context)) == DateCalendar.hijri;
  final HijriDate? h = hijri ? HijriDate.of(date) : null;
  if (h != null) {
    return (
      day: h.day,
      month: context.tr('calendar.hijri_months.${h.month}'),
      year: h.year,
    );
  }
  return (
    day: date.day,
    month: context.tr('circles.months.${date.month}'),
    year: date.year,
  );
}

String calendarDate(
  BuildContext context,
  DateTime date, {
  bool year = true,
  DateCalendar? calendar,
}) {
  final parts = calendarParts(context, date, calendar: calendar);
  return year
      ? '${parts.day} ${parts.month} ${parts.year}'
      : '${parts.day} ${parts.month}';
}

String calendarMonthTitle(BuildContext context, CalendarMonth month) =>
    '${calendarParts(context, month.first, calendar: month.calendar).month} '
    '${month.year}';

String calendarDateWithEra(
  BuildContext context,
  DateTime date,
  DateCalendar calendar,
) =>
    '${calendarDate(context, date, calendar: calendar)} '
    '${context.tr('calendar.era.${calendar.name}')}';
