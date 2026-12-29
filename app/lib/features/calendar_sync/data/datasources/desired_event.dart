import 'package:device_calendar_plus/device_calendar_plus.dart';

typedef DesiredEvents = Map<String, DesiredEvent>;

class DesiredEvent {
  const DesiredEvent({
    required this.title,
    required this.start,
    required this.end,
    required this.reminders,
    required this.zone,
    this.note,
    this.place,
    this.recurrence,
    this.until,
  });

  final String title;
  final DateTime start;
  final DateTime end;
  final List<Duration> reminders;

  /// The calendar repeats the event at the patient's wall clock across DST
  final String zone;
  final String? note;
  final String? place;
  final RecurrenceRule? recurrence;

  final DateTime? until;
}
