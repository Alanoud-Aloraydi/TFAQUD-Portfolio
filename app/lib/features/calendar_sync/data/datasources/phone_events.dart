import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/data/models/saved_event.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

/// The events on the phone's calendar
class PhoneEvents {
  const PhoneEvents(this._device);

  final DeviceCalendar _device;

  Future<String?> create(DesiredEvent event, String? calendarId) async {
    try {
      return await _device.createEvent(
        calendarId: calendarId,
        title: event.title,
        startDate: event.start,
        endDate: event.end,
        description: event.note,
        location: event.place,
        timeZone: event.zone,
        availability: EventAvailability.free,
        recurrenceRule: event.recurrence,
        reminders: event.reminders,
      );
    } on Exception {
      return null;
    }
  }

  Future<bool> delete(String key, SavedEvent event, Set<String> known) async {
    try {
      await _deleteById(event.id, repeats: repeatsByKey(key));
      return true;
    } on DeviceCalendarException catch (error) {
      if (error.errorCode != DeviceCalendarError.notFound) return false;
    } on Exception {
      return false;
    }
    final String? title = event.title;
    final DateTime? start = event.start;
    if (title == null || start == null) return true;
    try {
      final List<Event> found = await _device.listEvents(
        start,
        start.add(const Duration(minutes: 1)),
      );
      for (final Event item in found) {
        if (item.title != title || known.contains(item.eventId)) continue;
        await _deleteById(
          item.isRecurring ? item.eventId : item.instanceId,
          repeats: item.isRecurring,
        );
      }
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> _deleteById(String id, {required bool repeats}) => repeats
      ? _device.deleteRecurring(id, EventSpan.allEvents)
      : _device.deleteEvent(instanceId: id);
}
