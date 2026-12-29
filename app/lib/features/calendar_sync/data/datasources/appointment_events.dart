import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/calendar_sync/data/calendar_event_texts.dart';
import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/data/datasources/event_source.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';

class AppointmentEvents implements EventSource {
  const AppointmentEvents(this._appointments, this._texts);

  final AppointmentsUseCase _appointments;
  final CalendarEventTexts _texts;

  @override
  CalendarSyncCategory get category => CalendarSyncCategory.appointments;

  @override
  Future<DesiredEvents?> read(ReminderCircle circle, DateTime now) async {
    final result = await _appointments.appointments(circle.id);
    final List<CareAppointment>? appointments = result.tryGetSuccess();
    if (appointments == null) return null;
    final DesiredEvents desired = <String, DesiredEvent>{};
    for (final appointment in appointments) {
      if (appointment.status != AppointmentStatus.scheduled) continue;
      if (!circle.remindsOfAppointment(appointment.companionIds)) continue;
      // Uses the real moment since scheduledAt is a wall time for ordering
      final DateTime at = circle.clock
          .momentOf(appointment.scheduledOn, appointment.time)
          .toLocal();
      if (at.isBefore(now)) continue;
      // The date and time are in the key so an edit replaces the stale event
      final String key = eventKey(
        circle.id,
        category,
        '${appointment.id}:'
        '${appointment.scheduledOn.toIso8601String()}:${appointment.time}',
      );
      final String place = appointment.place?.trim() ?? '';
      desired[key] = DesiredEvent(
        title: _texts.appointment(circle.id, appointment),
        zone: circle.timeZone,
        note: _texts.appointmentNote(appointment),
        place: place.isEmpty ? null : place,
        start: at,
        end: at.add(const Duration(hours: 1)),
        reminders: <Duration>[
          const Duration(days: 1),
          appointment.reminderLead,
        ],
      );
    }
    return desired;
  }
}
