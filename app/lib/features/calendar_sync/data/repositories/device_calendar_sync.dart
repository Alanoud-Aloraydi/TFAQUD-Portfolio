import 'dart:async';

import 'package:app/core/utils/coalescing_runner.dart';
import 'package:app/core/utils/watched.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/calendar_sync/data/calendar_event_texts.dart';
import 'package:app/features/calendar_sync/data/datasources/appointment_events.dart';
import 'package:app/features/calendar_sync/data/datasources/calendar_access.dart';
import 'package:app/features/calendar_sync/data/datasources/calendar_store.dart';
import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/dose_events.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/data/datasources/event_reconciler.dart';
import 'package:app/features/calendar_sync/data/datasources/event_source.dart';
import 'package:app/features/calendar_sync/data/datasources/measurement_events.dart';
import 'package:app/features/calendar_sync/data/datasources/own_calendar.dart';
import 'package:app/features/calendar_sync/data/datasources/phone_events.dart';
import 'package:app/features/calendar_sync/data/datasources/snooze_events.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

class DeviceCalendarSync implements CalendarSync {
  factory DeviceCalendarSync(
    MedicationsUseCase medications,
    MeasurementsUseCase measurements,
    AppointmentsUseCase appointments, {
    Watched<Map<String, TaskSnooze>>? snoozes,
    DeviceCalendar? calendar,
    CalendarEventTexts? texts,
    DateTime Function()? clock,
  }) {
    final DeviceCalendar device = calendar ?? DeviceCalendar.instance;
    final CalendarEventTexts words = texts ?? calendarEventTexts;
    final CalendarAccess access = CalendarAccess(device);
    final DeviceCalendarSync sync = DeviceCalendarSync._(
      <EventSource>[
        DoseEvents(medications, words),
        MeasurementEvents(measurements, words),
        AppointmentEvents(appointments, words),
      ],
      SnoozeEvents(snoozes, words),
      access,
      EventReconciler(access, OwnCalendar(device, access), PhoneEvents(device)),
      clock ?? DateTime.now,
    );
    for (final Stream<Object?> changes in <Stream<Object?>>[
      medications.changes,
      measurements.changes,
      appointments.changes,
      ?snoozes?.changes,
    ]) {
      changes.listen((_) => unawaited(sync.refresh()));
    }
    return sync;
  }

  DeviceCalendarSync._(
    this._sources,
    this._snoozes,
    this._access,
    this._reconciler,
    this._now,
  );

  final List<EventSource> _sources;
  final SnoozeEvents _snoozes;
  final CalendarAccess _access;
  final EventReconciler _reconciler;
  final DateTime Function() _now;

  late final CoalescingRunner _runner = CoalescingRunner(_run);

  /// Null before the circles are known when a run would delete every event
  List<ReminderCircle>? _circles;
  int _session = 0;

  @override
  Future<void> sync(List<ReminderCircle> circles) {
    _circles = List<ReminderCircle>.unmodifiable(circles);
    return refresh();
  }

  @override
  Future<void> refresh() => _runner.run();

  @override
  Future<void> clear() async {
    _session++;
    _circles = null;
    _runner.dropPending();
    await _reconciler.removeAll(await CalendarStore.open());
  }

  @override
  Future<AppPermission> permission() => _access.read();

  @override
  Future<AppPermission> requestPermission() => _access.request();

  @override
  Future<bool> isEnabled(String circleId, CalendarSyncCategory category) async {
    final CalendarStore store = await CalendarStore.open();
    return store.readSelections().contains(selectionKey(circleId, category));
  }

  @override
  Future<bool> isCircleEnabled(String circleId) async {
    final CalendarStore store = await CalendarStore.open();
    return _keysOf(circleId).any(store.readSelections().contains);
  }

  @override
  Future<void> setEnabled(
    String circleId,
    CalendarSyncCategory category,
    bool value,
  ) => _choose(<String>[selectionKey(circleId, category)], value);

  @override
  Future<void> setCircleEnabled(String circleId, bool value) =>
      _choose(_keysOf(circleId), value);

  List<String> _keysOf(String circleId) => <String>[
    for (final CalendarSyncCategory category in CalendarSyncCategory.values)
      selectionKey(circleId, category),
  ];

  Future<void> _choose(List<String> keys, bool value) async {
    final CalendarStore store = await CalendarStore.open();
    final Set<String> selections = store.readSelections();
    final int before = selections.length;
    value ? selections.addAll(keys) : selections.removeAll(keys);
    if (selections.length == before) return;
    await store.writeSelections(selections);
    if (value) _access.preferFull();
    await refresh();
  }

  Future<void> _run() async {
    if (_circles == null) return;
    final CalendarStore store = await CalendarStore.open();
    final Set<String> selections = store.readSelections();
    final int session = _session;
    final List<ReminderCircle>? circles = _circles;
    if (circles == null) return;
    final DateTime now = _now();
    final DesiredEvents desired = <String, DesiredEvent>{};
    // Unreadable categories keep their events rather than leaving the calendar
    final Set<String> unread = <String>{};
    for (final ReminderCircle circle in circles) {
      for (final EventSource source in _sources) {
        if (session != _session) return;
        final String selection = selectionKey(circle.id, source.category);
        if (!selections.contains(selection)) continue;
        switch (await source.read(circle, now)) {
          case final DesiredEvents events:
            desired.addAll(events);
          case null:
            unread.add(selection);
        }
      }
    }
    desired.addAll(_snoozes.of(circles, selections));
    if (session != _session) return;
    await _reconciler.reconcile(
      store,
      desired,
      unread: unread,
      now: now,
      isCurrent: () => session == _session,
    );
  }
}
