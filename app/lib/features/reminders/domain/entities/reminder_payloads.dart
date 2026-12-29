library;

import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

const String doseReminderPayload = 'dose:';

const String measurementReminderPayload = 'measurement:';

const String appointmentReminderPayload = 'appointment:';

const String keepRemindersPayload = 'reminders:keep';

bool isReminderPayload(String payload) =>
    payload.startsWith(doseReminderPayload) ||
    payload.startsWith(measurementReminderPayload) ||
    payload.startsWith(appointmentReminderPayload) ||
    payload == keepRemindersPayload;

const String doseSnoozePayload = 'dose-snooze:';

const String measurementSnoozePayload = 'measurement-snooze:';

String snoozePayloadOf(SnoozedTask task) => switch (task) {
  SnoozedTask.dose => doseSnoozePayload,
  SnoozedTask.measurement => measurementSnoozePayload,
};

SnoozedTask snoozedTaskOf(String payload) =>
    payload.startsWith(measurementReminderPayload) ||
        payload.startsWith(measurementSnoozePayload)
    ? SnoozedTask.measurement
    : SnoozedTask.dose;
