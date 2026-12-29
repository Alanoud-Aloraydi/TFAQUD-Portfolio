import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';

const String _textSeparator = '\u001F';

String payloadWithText(
  String payload,
  String title,
  String body, {
  String? snoozeKey,
  String? subject,
}) => <String>[
  payload,
  title,
  body,
  if (snoozeKey != null && subject != null) ...<String>[snoozeKey, subject],
].join(_textSeparator);

(String, String)? reminderText(String payload) {
  final List<String> parts = payload.split(_textSeparator);
  return parts.length >= 3 ? (parts[1], parts[2]) : null;
}

(String, String)? snoozeTarget(String payload) {
  final List<String> parts = payload.split(_textSeparator);
  return parts.length == 5 ? (parts[3], parts[4]) : null;
}

String? reminderCircleId(String payload) {
  final String plain =
      (isSnoozeTap(payload)
              ? payload.substring(snoozeTapPrefix.length)
              : payload)
          .split(_textSeparator)
          .first;
  for (final String prefix in <String>[
    doseReminderPayload,
    measurementReminderPayload,
    appointmentReminderPayload,
    doseSnoozePayload,
    measurementSnoozePayload,
  ]) {
    if (plain.startsWith(prefix) && plain.length > prefix.length) {
      return plain.substring(prefix.length).split(appointmentIdMark).first;
    }
  }
  return null;
}
