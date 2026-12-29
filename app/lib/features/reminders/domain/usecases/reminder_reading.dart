import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';

class ReminderReading {
  final List<(ReminderCircle, DoseOccurrence)> doses =
      <(ReminderCircle, DoseOccurrence)>[];
  final List<(ReminderCircle, MeasurementOccurrence)> measurements =
      <(ReminderCircle, MeasurementOccurrence)>[];
  final List<(ReminderCircle, CareAppointment)> appointments =
      <(ReminderCircle, CareAppointment)>[];
  DateTime? until;
}

Future<ReminderReading?> readReminders({
  required List<ReminderCircle> circles,
  required DateTime now,
  required ReminderSources sources,
  required bool Function() stale,
}) async {
  final ReminderReading reading = ReminderReading();
  for (final ReminderCircle circle in circles) {
    // Days as UTC dates so the phone's own DST never moves one
    final DateTime today = circle.clock.today(now);
    final DateTime from = DateTime.utc(today.year, today.month, today.day);
    final DateTime to = from.add(const Duration(days: reminderDays - 1));
    final DateTime end = circle.clock.momentOf(
      from.add(const Duration(days: reminderDays)),
      '00:00',
    );
    final DateTime? until = reading.until;
    if (until == null || end.isBefore(until)) reading.until = end;
    final result = await sources.medications.getOccurrences(
      circle.id,
      from,
      to,
    );
    if (stale()) return null;
    final List<DoseOccurrence>? list = result.tryGetSuccess();
    if (list == null) return null;
    for (final DoseOccurrence dose in list) {
      reading.doses.add((circle, dose));
    }
    final MeasurementsUseCase? measurements = sources.measurements;
    if (measurements != null) {
      final tasks = await measurements.occurrences(circle.id, from, to);
      if (stale() || tasks.isError()) return null;
      for (final MeasurementOccurrence task in tasks.getOrThrow()) {
        reading.measurements.add((circle, task));
      }
    }
    final AppointmentsUseCase? appointments = sources.appointments;
    if (appointments != null) {
      final visits = await appointments.appointments(circle.id);
      if (stale() || visits.isError()) return null;
      for (final CareAppointment visit in visits.getOrThrow()) {
        if (circle.remindsOfAppointment(visit.companionIds)) {
          reading.appointments.add((circle, visit));
        }
      }
    }
  }
  return reading;
}

class ReminderSources {
  const ReminderSources(
    this.medications, {
    this.measurements,
    this.appointments,
  });

  final MedicationsUseCase medications;
  final MeasurementsUseCase? measurements;
  final AppointmentsUseCase? appointments;
}
