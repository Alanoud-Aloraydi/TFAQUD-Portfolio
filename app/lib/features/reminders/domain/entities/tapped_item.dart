import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';

String? tappedItemKey(String tap) {
  if (pushKind(tap) != null) return pushTapItem(tap);
  if (snoozeTarget(tap) case (final String key, _)) return key;
  if (!tap.startsWith(appointmentReminderPayload)) return null;
  final List<String> parts = tap
      .substring(appointmentReminderPayload.length)
      .split(appointmentIdMark);
  return parts.length == 2 ? appointmentItemKey(parts[0], parts[1]) : null;
}
