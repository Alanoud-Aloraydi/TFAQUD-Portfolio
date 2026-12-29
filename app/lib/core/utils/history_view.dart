import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/utils/history_filter.dart';

class HistoryView<T> {
  HistoryView(
    List<T> items,
    HistoryFilter wanted, {
    required DateTime Function(T item) dayOf,
    required (String?, String?) Function(T item) byOf,
    DateCalendar calendar = DateCalendar.gregorian,
  }) : months = HistoryFilter.monthsOf(items.map(dayOf), calendar: calendar),
       people = HistoryFilter.peopleOf(items.map(byOf)) {
    filter = wanted.within(months, people);
    shown = <T>[
      for (final T item in items)
        if (filter.shows(dayOf(item), byOf(item), calendar: calendar)) item,
    ];
  }

  final List<DateTime> months;

  final Map<String, String> people;

  late final HistoryFilter filter;

  late final List<T> shown;
}
