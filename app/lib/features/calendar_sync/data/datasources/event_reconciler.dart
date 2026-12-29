import 'package:app/features/calendar_sync/data/datasources/calendar_access.dart';
import 'package:app/features/calendar_sync/data/datasources/calendar_store.dart';
import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/data/datasources/own_calendar.dart';
import 'package:app/features/calendar_sync/data/datasources/phone_events.dart';
import 'package:app/features/calendar_sync/data/models/saved_event.dart';

/// Brings the calendar to the wanted events and touches only what differs
class EventReconciler {
  const EventReconciler(this._access, this._own, this._events);

  final CalendarAccess _access;
  final OwnCalendar _own;
  final PhoneEvents _events;

  static const Duration _extendWithin = Duration(days: 7);

  /// Stops without saving when the run is no longer the current one
  Future<void> reconcile(
    CalendarStore store,
    DesiredEvents desired, {
    required Set<String> unread,
    required DateTime now,
    required bool Function() isCurrent,
  }) async {
    final Map<String, SavedEvent> saved = store.readEvents();
    await _own.forgetIfDeleted(store, saved);
    final List<String> stale = <String>[
      for (final MapEntry<String, SavedEvent> entry in saved.entries)
        if (switch (desired[entry.key]) {
          final DesiredEvent wanted => _differs(
            entry.value,
            wanted,
            store.calendarId,
            now,
          ),
          null => !unread.contains(groupOf(entry.key)),
        })
          entry.key,
    ];
    if (stale.isNotEmpty && await _access.isFull()) {
      if (!await _deleteAll(stale, saved, isCurrent)) return;
    }
    if (!await _createMissing(store, desired, saved, isCurrent)) return;
    if (!isCurrent()) return;
    await store.writeEvents(saved);
    if (saved.isEmpty && store.calendarId != null && await _access.isFull()) {
      await _own.delete(store);
    }
  }

  Future<void> removeAll(CalendarStore store) async {
    final Map<String, SavedEvent> saved = store.readEvents();
    final String? own = store.calendarId;
    if ((saved.isNotEmpty || own != null) && await _access.isFull()) {
      if (own != null && await _own.delete(store)) {
        saved.removeWhere(
          (String _, SavedEvent event) => event.calendar == own,
        );
      }
      await _deleteAll(saved.keys.toList(), saved, () => true);
    }
    await store.writeEvents(saved);
  }

  bool _differs(
    SavedEvent saved,
    DesiredEvent wanted,
    String? own,
    DateTime now,
  ) {
    final DateTime? until = saved.until;
    final bool endsSoon =
        until != null && until.difference(now) < _extendWithin;
    final bool elsewhere = own != null && saved.calendar != own;
    return wanted.title != saved.title || endsSoon || elsewhere;
  }

  Future<bool> _deleteAll(
    List<String> keys,
    Map<String, SavedEvent> saved,
    bool Function() isCurrent,
  ) async {
    final Set<String> known = <String>{
      for (final SavedEvent event in saved.values) event.id,
    };
    for (final String key in keys) {
      if (!isCurrent()) return false;
      if (await _events.delete(key, saved[key]!, known)) saved.remove(key);
    }
    return true;
  }

  Future<bool> _createMissing(
    CalendarStore store,
    DesiredEvents desired,
    Map<String, SavedEvent> saved,
    bool Function() isCurrent,
  ) async {
    final List<MapEntry<String, DesiredEvent>> missing = desired.entries
        .where((MapEntry<String, DesiredEvent> e) => !saved.containsKey(e.key))
        .toList();
    if (missing.isEmpty) return true;
    final String? calendarId = await _own.open(store);
    for (final MapEntry<String, DesiredEvent> entry in missing) {
      if (!isCurrent()) return false;
      final String? id = await _events.create(entry.value, calendarId);
      if (id == null) continue;
      saved[entry.key] = SavedEvent(
        id,
        title: entry.value.title,
        start: entry.value.start,
        until: entry.value.until,
        calendar: calendarId,
      );
    }
    return true;
  }
}
