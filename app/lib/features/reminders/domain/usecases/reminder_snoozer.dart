import 'package:app/features/snoozes/domain/entities/snooze_share.dart';

import 'dart:async';

import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/reminders/domain/entities/reminder_texts.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/repositories/snooze_store.dart';
import 'package:app/features/reminders/domain/usecases/reminder_permission.dart';
import 'package:app/features/reminders/domain/usecases/reminders_enabled.dart';
import 'package:app/features/reminders/domain/usecases/snooze_ledger.dart';
import 'package:app/features/reminders/domain/usecases/snooze_reminder.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/snoozes/domain/repositories/snooze_sharing.dart';

class ReminderSnoozer {
  ReminderSnoozer({
    required this.ledger,
    required this.phone,
    required this.permission,
    required this.enabled,
    required this.texts,
    required this.circles,
    this.sharing,
  });

  final SnoozeLedger ledger;
  final PhoneNotifications phone;
  final ReminderPermission permission;
  final RemindersEnabled enabled;
  final ReminderTexts texts;
  final List<ReminderCircle> Function() circles;
  final SnoozeSharing? sharing;

  // With ask a phone never asked asks now and its answer counts
  Future<bool> allowed({required bool ask}) async {
    if (!enabled.on.value) return false;
    final AppPermission answer = await permission.ask(request: ask);
    return answer.usable || (!ask && answer == AppPermission.notAsked);
  }

  Future<bool> snooze(SnoozableTask task, Duration after) {
    final ReminderCircle circle = _circle(task.circleId);
    return _put(
      task,
      after,
      title: texts.title(circle, task.task),
      body: texts.body(circle, task.task, task.subject),
    );
  }

  // The notification carries its own words so no reading is needed
  Future<bool> snoozeTap(String tap) async {
    if (!isSnoozeTap(tap)) return false;
    final String payload = tap.substring(snoozeTapPrefix.length);
    final String? circleId = reminderCircleId(payload);
    final (String, String)? text = reminderText(payload);
    final (String, String)? target = snoozeTarget(payload);
    if (circleId == null || text == null || target == null) return false;
    return _put(
      SnoozableTask(
        circleId: circleId,
        key: target.$1,
        task: snoozedTaskOf(payload),
        subject: target.$2,
      ),
      notificationSnooze,
      title: text.$1,
      body: text.$2,
    );
  }

  // False and nothing changes while the reminders are off or refused
  Future<bool> _put(
    SnoozableTask task,
    Duration after, {
    required String title,
    required String body,
  }) async {
    final TaskSnooze snooze = task.until(ledger.now().toUtc().add(after));
    if (!await allowed(ask: true)) return false;
    await ledger.read();
    final DateTime now = ledger.now().toUtc();
    ledger.entries.removeWhere(
      (String _, SnoozeSlot entry) => !entry.snooze.at.isAfter(now),
    );
    final SnoozeSlot? earlier = ledger.entries.remove(task.key);
    final int slot = earlier?.slot ?? ledger.freeSlot();
    ledger.entries[task.key] = (snooze: snooze, slot: slot);
    await _cancelPlanned(task.key);
    await setSnoozeReminder(
      phone,
      key: task.key,
      slot: slot,
      snooze: snooze,
      title: title,
      body: body,
    );
    await ledger.save();
    // A failed share leaves the reminder as it was
    if (snoozeShareOf(task.key, after) case final SnoozeShare share) {
      unawaited(sharing?.share(share));
    }
    return true;
  }

  Future<void> _cancelPlanned(String key) async {
    final Map<int, String> pending = await phone.pending();
    for (final MapEntry<int, String> entry in pending.entries) {
      if (isReminderPayload(entry.value) &&
          snoozeTarget(entry.value)?.$1 == key) {
        await phone.cancel(entry.key);
      }
    }
  }

  ReminderCircle _circle(String id) =>
      circles().where((ReminderCircle item) => item.id == id).firstOrNull ??
      ReminderCircle(
        id: id,
        name: '',
        viewerId: null,
        viewerIsPatient: false,
        timeZone: defaultPatientZone,
      );
}
