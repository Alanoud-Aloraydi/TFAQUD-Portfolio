import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';

typedef CalendarChoice = ({AppPermission access, bool chosen});

/// The choice to put circles on the calendar of the phone
class CalendarChoices {
  const CalendarChoices(this._calendar);

  final CalendarSync _calendar;

  // Chosen when any of the circles is
  Future<CalendarChoice> read(List<String> circleIds) async {
    bool chosen = false;
    for (final String id in circleIds) {
      chosen = await _calendar.isCircleEnabled(id) || chosen;
    }
    return (access: await _calendar.permission(), chosen: chosen);
  }

  Future<AppPermission> askPermission() => _calendar.requestPermission();

  Future<void> choose(List<String> circleIds, {required bool on}) async {
    for (final String id in circleIds) {
      await _calendar.setCircleEnabled(id, on);
    }
  }
}
