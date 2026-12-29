import 'package:app/core/localization/app_calendar.dart';
import 'package:flutter/widgets.dart';

class CalendarScope extends InheritedNotifier<ValueNotifier<DateCalendar>> {
  CalendarScope({super.key, required super.child})
    : super(notifier: AppCalendar.choice);

  static DateCalendar of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<CalendarScope>()
          ?.notifier
          ?.value ??
      AppCalendar.choice.value;
}
