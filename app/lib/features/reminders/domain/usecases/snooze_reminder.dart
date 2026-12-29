import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

Future<void> setSnoozeReminder(
  PhoneNotifications phone, {
  required String key,
  required int slot,
  required TaskSnooze snooze,
  required String title,
  required String body,
}) => phone.schedule(
  ScheduledNotification(
    id: cardSnoozeIdBase + slot,
    at: snooze.at,
    title: title,
    body: body,
    payload: payloadWithText(
      '${snoozePayloadOf(snooze.task)}${snooze.circleId}',
      title,
      body,
      snoozeKey: key,
      subject: snooze.subject,
    ),
    thread: snooze.circleId,
    snoozable: true,
  ),
);
