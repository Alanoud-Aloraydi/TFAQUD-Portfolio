import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/utils/calendar_month.dart';
import 'package:equatable/equatable.dart';

class HistoryFilter extends Equatable {
  const HistoryFilter({this.month, this.person});

  static const HistoryFilter all = HistoryFilter();

  final DateTime? month;
  final String? person;

  HistoryFilter withMonth(DateTime? month) =>
      HistoryFilter(month: month, person: person);

  HistoryFilter withPerson(String? person) =>
      HistoryFilter(month: month, person: person);

  bool shows(
    DateTime on,
    (String?, String?) by, {
    DateCalendar calendar = DateCalendar.gregorian,
  }) =>
      (month == null || _firstDayOf(on, calendar) == month) &&
      (person == null || person == personKey(by.$1, by.$2));

  HistoryFilter within(List<DateTime> months, Map<String, String> people) =>
      HistoryFilter(
        month: months.contains(month) ? month : null,
        person: people.containsKey(person) ? person : null,
      );

  static String? personKey(String? accountId, String? name) =>
      accountId ?? ((name == null || name.trim().isEmpty) ? null : name);

  static List<DateTime> monthsOf(
    Iterable<DateTime> moments, {
    DateCalendar calendar = DateCalendar.gregorian,
  }) =>
      <DateTime>{for (final DateTime at in moments) _firstDayOf(at, calendar)}
          .toList()
        ..sort((DateTime a, DateTime b) => b.compareTo(a));

  static Map<String, String> peopleOf(Iterable<(String?, String?)> records) =>
      <String, String>{
        for (final (String? account, String? name) in records)
          if (personKey(account, name) case final String key) key: name ?? '',
      };

  static DateTime _firstDayOf(DateTime day, DateCalendar calendar) =>
      CalendarMonth.of(day, calendar).first;

  @override
  List<Object?> get props => <Object?>[month, person];
}
