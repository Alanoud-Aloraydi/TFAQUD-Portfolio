library;

import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/reminder_texts.dart';
import 'package:app/features/reminders/domain/usecases/planned_appointments.dart';
import 'package:app/features/reminders/domain/usecases/planned_measurements.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';

export 'package:app/features/reminders/domain/entities/appointment_lead.dart';
export 'package:app/features/reminders/domain/entities/reminder_texts.dart';
export 'package:app/features/reminders/domain/entities/reminder_limits.dart';
export 'package:app/features/reminders/domain/usecases/reminder_permission.dart';

List<ScheduledNotification> planDoseReminders({
  List<(ReminderCircle, DoseOccurrence)> doses =
      const <(ReminderCircle, DoseOccurrence)>[],
  List<(ReminderCircle, MeasurementOccurrence)> measurements =
      const <(ReminderCircle, MeasurementOccurrence)>[],
  List<(ReminderCircle, CareAppointment)> appointments =
      const <(ReminderCircle, CareAppointment)>[],
  required DateTime now,
  required ReminderTexts texts,
  DateTime? until,
  int limit = maxDoseReminders,
  Set<String> snoozed = const <String>{},
}) {
  final DateTime earliest = now.toUtc().add(reminderMargin);
  bool inWindow(DateTime at) =>
      at.isAfter(earliest) && (until == null || at.isBefore(until));
  final List<PlannedReminder> upcoming = <PlannedReminder>[
    ...plannedDoses(doses, texts, inWindow, snoozed),
    ...plannedMeasurements(measurements, texts, inWindow, snoozed),
    ...plannedAppointments(appointments, texts, inWindow),
  ]..sort((PlannedReminder a, PlannedReminder b) => a.at.compareTo(b.at));
  return numberedReminders(upcoming.take(limit).toList(), texts);
}
