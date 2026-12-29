import 'package:app/core/localization/service_texts.dart';
import 'package:app/features/calendar_sync/data/datasources/calendar_access.dart';
import 'package:app/features/calendar_sync/data/datasources/calendar_store.dart';
import 'package:app/features/calendar_sync/data/models/saved_event.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

/// The calendar the app makes apart from the person's own
class OwnCalendar {
  const OwnCalendar(this._device, this._access);

  final DeviceCalendar _device;
  final CalendarAccess _access;

  static const String _color = '#C4B5E0';

  Future<String?> open(CalendarStore store) async {
    final String? known = store.calendarId;
    if (known != null) return known;
    if (!await _access.isFull()) return null;
    try {
      for (final Calendar left in await _device.listCalendars()) {
        if (left.name == ServiceTexts.calendarName && !left.readOnly) {
          await _device.deleteCalendar(left.id);
        }
      }
      final String id = await _device.createCalendar(
        name: ServiceTexts.calendarName,
        colorHex: _color,
      );
      await store.writeCalendarId(id);
      return id;
    } on Exception {
      return null;
    }
  }

  /// The person may delete it from the phone and its events go with it
  Future<void> forgetIfDeleted(
    CalendarStore store,
    Map<String, SavedEvent> saved,
  ) async {
    final String? own = store.calendarId;
    if (own == null || !await _access.isFull()) return;
    try {
      final List<Calendar> calendars = await _device.listCalendars();
      if (calendars.any((Calendar calendar) => calendar.id == own)) return;
    } on Exception {
      return;
    }
    saved.removeWhere((String _, SavedEvent event) => event.calendar == own);
    await store.forgetCalendar();
  }

  Future<bool> delete(CalendarStore store) async {
    final String? own = store.calendarId;
    if (own == null) return true;
    try {
      await _device.deleteCalendar(own);
    } on DeviceCalendarException catch (error) {
      if (error.errorCode != DeviceCalendarError.notFound) return false;
    } on Exception {
      return false;
    }
    await store.forgetCalendar();
    return true;
  }
}
