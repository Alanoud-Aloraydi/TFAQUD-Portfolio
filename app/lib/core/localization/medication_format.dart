import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/utils/calendar_month.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/core/widgets/calendar_scope.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

String formatMedicationNumber(double value) =>
    value.toString().replaceFirst(RegExp(r'\.0$'), '');

String formatMedicationDate(BuildContext context, DateTime date) =>
    calendarDate(context, date);

String formatMonth(BuildContext context, DateTime first) => calendarMonthTitle(
  context,
  CalendarMonth.of(first, CalendarScope.of(context)),
);

String formatMedicationPeriod(
  BuildContext context,
  DateTime start,
  DateTime? end, {
  DateTime? today,
}) => end == null
    ? formatStartDate(context, start, today: today)
    : context.tr(
        'medications.period',
        args: [
          formatMedicationDate(context, start),
          formatMedicationDate(context, end),
        ],
      );

String formatStartDate(
  BuildContext context,
  DateTime start, {
  DateTime? today,
}) {
  final bool started =
      today != null && !scheduleDay(start).isAfter(scheduleDay(today));
  return context.tr(
    started ? 'medications.started_on' : 'medications.starts_on',
    args: [formatMedicationDate(context, start)],
  );
}

String formatMonthDays(BuildContext context, List<int> days) => context.tr(
  'medications.monthly_days',
  args: <String>[
    (days.toList()..sort()).join(context.tr('medications.list_separator')),
  ],
);

String formatInterval(BuildContext context, int days) => context.tr(
  'medications.every',
  args: <String>[arabicCount(context, ArabicCount.days, days)],
);
