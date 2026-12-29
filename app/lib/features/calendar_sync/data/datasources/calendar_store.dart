import 'dart:convert';

import 'package:app/features/calendar_sync/data/models/saved_event.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the phone remembers about the calendar between runs
class CalendarStore {
  const CalendarStore(this._prefs);

  static Future<CalendarStore> open() async =>
      CalendarStore(await SharedPreferences.getInstance());

  static const String _selectionsKey = 'calendar_sync_selections';
  static const String _eventsKey = 'calendar_sync_events';
  static const String _calendarKey = 'calendar_sync_calendar';

  final SharedPreferences _prefs;

  Set<String> readSelections() =>
      (_prefs.getStringList(_selectionsKey) ?? const <String>[]).toSet();

  Future<void> writeSelections(Set<String> selections) =>
      _prefs.setStringList(_selectionsKey, selections.toList());

  /// The calendar the app made on this phone
  String? get calendarId => _prefs.getString(_calendarKey);

  Future<void> writeCalendarId(String id) => _prefs.setString(_calendarKey, id);

  Future<void> forgetCalendar() => _prefs.remove(_calendarKey);

  Map<String, SavedEvent> readEvents() {
    final String? raw = _prefs.getString(_eventsKey);
    if (raw == null) return <String, SavedEvent>{};
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return <String, SavedEvent>{};
      return <String, SavedEvent>{
        for (final MapEntry<String, dynamic> entry in decoded.entries)
          if (SavedEvent.fromJson(entry.value) case final SavedEvent event)
            entry.key: event,
      };
    } on FormatException {
      return <String, SavedEvent>{};
    }
  }

  Future<void> writeEvents(Map<String, SavedEvent> events) async {
    if (events.isEmpty) {
      await _prefs.remove(_eventsKey);
      return;
    }
    await _prefs.setString(
      _eventsKey,
      jsonEncode(<String, Map<String, String>>{
        for (final MapEntry<String, SavedEvent> entry in events.entries)
          entry.key: entry.value.toJson(),
      }),
    );
  }
}
