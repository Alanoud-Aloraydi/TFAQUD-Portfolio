import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/reminder_texts.dart';
import 'package:app/features/reminders/domain/usecases/reminder_permission.dart';
import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';

List<PlannedReminder> plannedMeasurements(
  List<(ReminderCircle, MeasurementOccurrence)> measurements,
  ReminderTexts texts,
  bool Function(DateTime at) inWindow,
  Set<String> snoozed,
) => <PlannedReminder>[
  for (final (ReminderCircle circle, MeasurementOccurrence task)
      in measurements)
    if (task.record == null &&
        (task.status == MeasurementStatus.upcoming ||
            task.status == MeasurementStatus.due) &&
        inWindow(circle.clock.momentOf(task.scheduledOn, task.time)) &&
        !snoozed.contains(measurementSnoozeKey(circle.id, task)))
      PlannedReminder(
        at: circle.clock.momentOf(task.scheduledOn, task.time),
        circle: circle,
        title: texts.title(circle, SnoozedTask.measurement),
        body: texts.body(circle, SnoozedTask.measurement, task.kind.name),
        prefix: measurementReminderPayload,
        snoozeKey: measurementSnoozeKey(circle.id, task),
        subject: task.kind.name,
      ),
];

List<PlannedReminder> plannedDoses(
  List<(ReminderCircle, DoseOccurrence)> doses,
  ReminderTexts texts,
  bool Function(DateTime at) inWindow,
  Set<String> snoozed,
) => <PlannedReminder>[
  for (final (ReminderCircle circle, DoseOccurrence dose) in doses)
    if (dose.record == null &&
        inWindow(doseMoment(circle.clock, dose)) &&
        !snoozed.contains(doseSnoozeKey(circle.id, dose)))
      PlannedReminder(
        at: doseMoment(circle.clock, dose),
        circle: circle,
        title: texts.title(circle, SnoozedTask.dose),
        body: texts.body(circle, SnoozedTask.dose, dose.name),
        prefix: doseReminderPayload,
        snoozeKey: doseSnoozeKey(circle.id, dose),
        subject: dose.name,
      ),
];

class PlannedReminder {
  const PlannedReminder({
    required this.at,
    required this.circle,
    required this.title,
    required this.body,
    required this.prefix,
    this.snoozeKey,
    this.subject,
    this.appointmentId,
  });

  final DateTime at;
  final ReminderCircle circle;
  final String title;
  final String body;
  final String prefix;

  final String? snoozeKey;
  final String? subject;

  final String? appointmentId;

  bool get snoozable => snoozeKey != null;

  String get payloadHead => switch (appointmentId) {
    final String id => '$prefix${circle.id}$appointmentIdMark$id',
    null => '$prefix${circle.id}',
  };
}
