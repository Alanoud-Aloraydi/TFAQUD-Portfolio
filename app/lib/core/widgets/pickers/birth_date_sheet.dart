import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/utils/birth_date_rules.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/core/widgets/calendar_scope.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:app/core/widgets/pickers/date_wheel_choice.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

Future<DateTime?> showBirthDateSheet(
  BuildContext context, {
  DateTime? selected,
  DateTime? today,
  int youngestAge = 0,
}) {
  return showGlassSheet<DateTime>(
    context,
    title: context.tr('circles.birth_date'),
    builder: (BuildContext context) => BirthDateSheet(
      selected: selected,
      today: today ?? latestToday(),
      youngestAge: youngestAge,
    ),
  );
}

String formatBirthDate(BuildContext context, DateTime date) =>
    calendarDate(context, date);

class BirthDateSheet extends StatelessWidget {
  const BirthDateSheet({
    super.key,
    this.selected,
    required this.today,
    this.youngestAge = 0,
  });

  final DateTime? selected;
  final DateTime today;

  final int youngestAge;

  @override
  Widget build(BuildContext context) {
    final DateTime last = BirthDateRules.yearsBefore(
      DateUtils.dateOnly(today),
      youngestAge,
    );
    return DateWheelSheet(
      confirmLabel: context.tr('circles.date_confirm'),
      initialDate: BirthDateRules.clamp(
        selected?.year ?? today.year - 40,
        selected?.month ?? 1,
        selected?.day ?? 1,
        last,
      ),
      firstDate: DateTime(BirthDateRules.firstYear),
      lastDate: last,
      offerCalendars: true,
    );
  }
}

String? birthDateNote(BuildContext context, DateTime? date) {
  if (date == null) return null;
  final DateCalendar other = CalendarScope.of(context) == DateCalendar.hijri
      ? DateCalendar.gregorian
      : DateCalendar.hijri;
  return context.tr(
    'calendar.matches',
    args: <String>[calendarDateWithEra(context, date, other)],
  );
}
