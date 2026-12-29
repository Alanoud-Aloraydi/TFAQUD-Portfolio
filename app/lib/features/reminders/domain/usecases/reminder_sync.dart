import 'package:app/core/reminders/shared_snooze.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/usecases/reminder_plan.dart';
import 'package:app/features/reminders/domain/usecases/reminder_reading.dart';
import 'package:app/features/reminders/domain/usecases/reminders_enabled.dart';
import 'package:app/features/reminders/domain/usecases/snooze_ledger.dart';
import 'package:app/features/reminders/domain/usecases/snooze_reminder.dart';
import 'package:app/features/reminders/domain/usecases/snooze_settling.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/core/utils/coalescing_runner.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';

class ReminderSync {
  ReminderSync({
    required this.sources,
    required this.phone,
    required this.permission,
    required this.ledger,
    required this.enabled,
    required this.texts,
    required this.fromServer,
  });

  final ReminderSources sources;
  final PhoneNotifications phone;
  final ReminderPermission permission;
  final SnoozeLedger ledger;
  final RemindersEnabled enabled;
  final ReminderTexts texts;
  final bool Function() fromServer;

  List<ReminderCircle> circles = const <ReminderCircle>[];
  late final CoalescingRunner _runner = CoalescingRunner(_run);
  bool _asked = false;

  int _session = 0;

  Future<void> sync(List<ReminderCircle> circles) {
    this.circles = List<ReminderCircle>.unmodifiable(circles);
    return refresh();
  }

  Future<void> refresh() => _runner.run();

  Future<void> clear() async {
    _session++;
    circles = const <ReminderCircle>[];
    _runner.dropPending();
    await phone.cancelAll();
    await ledger.drop();
  }

  Future<void> _run() async {
    final int session = _session;
    bool stale() => session != _session;
    if (!enabled.on.value) {
      await phone.cancelAll();
      return ledger.drop();
    }
    final List<ScheduledNotification>? planned = circles.isEmpty
        ? const <ScheduledNotification>[]
        : await readAndPlan(
            circles: circles,
            sources: sources,
            phone: phone,
            ledger: ledger,
            texts: texts,
            stale: stale,
            fromServer: fromServer(),
          );
    if (planned == null) return;
    // iOS shows it only the first time
    if (planned.isNotEmpty) {
      final bool first = !_asked;
      _asked = true;
      await permission.ask(request: first);
      if (stale()) return;
    }
    await replaceReminders(phone, planned, stale);
  }
}

Future<List<ScheduledNotification>?> readAndPlan({
  required List<ReminderCircle> circles,
  required ReminderSources sources,
  required PhoneNotifications phone,
  required SnoozeLedger ledger,
  required ReminderTexts texts,
  required bool Function() stale,
  bool fromServer = false,
}) async {
  final ReminderReading? reading = await readReminders(
    circles: circles,
    now: ledger.now(),
    sources: sources,
    stale: stale,
  );
  if (reading == null) return null;
  await settleSnoozes(ledger, phone, reading.doses, reading.measurements);
  if (stale()) return null;
  await restoreOwnSnoozes(ledger, phone, reading, texts);
  if (fromServer) return const <ScheduledNotification>[];
  return planDoseReminders(
    doses: reading.doses,
    measurements: reading.measurements,
    appointments: reading.appointments,
    now: ledger.now(),
    texts: texts,
    until: reading.until,
    limit: maxDoseReminders - ledger.entries.length,
    snoozed: <String>{
      ...ledger.entries.keys,
      ...putOffByOthers(reading.doses, reading.measurements, ledger.now()),
    },
  );
}

Set<String> putOffByOthers(
  List<(ReminderCircle, DoseOccurrence)> doses,
  List<(ReminderCircle, MeasurementOccurrence)> measurements,
  DateTime now,
) => <String>{
  for (final (ReminderCircle circle, DoseOccurrence dose) in doses)
    if (dose.snooze?.waitsAt(now) ?? false) doseSnoozeKey(circle.id, dose),
  for (final (ReminderCircle circle, MeasurementOccurrence task)
      in measurements)
    if (task.snooze?.waitsAt(now) ?? false)
      measurementSnoozeKey(circle.id, task),
};

Future<void> replaceReminders(
  PhoneNotifications phone,
  List<ScheduledNotification> planned,
  bool Function() stale,
) async {
  final Set<int> keep = <int>{
    for (final ScheduledNotification notification in planned) notification.id,
  };
  final Map<int, String> pending = await phone.pending();
  for (final MapEntry<int, String> entry in pending.entries) {
    if (stale()) return;
    if (isReminderPayload(entry.value) && !keep.contains(entry.key)) {
      await phone.cancel(entry.key);
    }
  }
  for (final ScheduledNotification notification in planned) {
    if (stale()) return;
    await phone.schedule(notification);
  }
}

Future<void> restoreOwnSnoozes(
  SnoozeLedger ledger,
  PhoneNotifications phone,
  ReminderReading reading,
  ReminderTexts texts,
) async {
  await ledger.read();
  final DateTime now = ledger.now();
  final List<(String, TaskSnooze, String, String)>
  own = <(String, TaskSnooze, String, String)>[
    for (final (ReminderCircle circle, DoseOccurrence dose) in reading.doses)
      if (dose.record == null && ownWaitingSnooze(circle, dose.snooze, now))
        (
          doseSnoozeKey(circle.id, dose),
          taskSnoozeOf(circle, SnoozedTask.dose, dose.name, dose.snooze!),
          texts.title(circle, SnoozedTask.dose),
          texts.body(circle, SnoozedTask.dose, dose.name),
        ),
    for (final (ReminderCircle circle, MeasurementOccurrence task)
        in reading.measurements)
      if (measurementOpen(task) && ownWaitingSnooze(circle, task.snooze, now))
        (
          measurementSnoozeKey(circle.id, task),
          taskSnoozeOf(
            circle,
            SnoozedTask.measurement,
            task.kind.name,
            task.snooze!,
          ),
          texts.title(circle, SnoozedTask.measurement),
          texts.body(circle, SnoozedTask.measurement, task.kind.name),
        ),
  ];
  bool changed = false;
  for (final (String key, TaskSnooze snooze, String title, String body)
      in own) {
    if (ledger.entries.containsKey(key)) continue;
    final int slot = ledger.freeSlot();
    ledger.entries[key] = (snooze: snooze, slot: slot);
    await setSnoozeReminder(
      phone,
      key: key,
      slot: slot,
      snooze: snooze,
      title: title,
      body: body,
    );
    changed = true;
  }
  if (changed) await ledger.save();
}

bool measurementOpen(MeasurementOccurrence task) =>
    task.record == null &&
    task.status != MeasurementStatus.read &&
    task.status != MeasurementStatus.skipped;

bool ownWaitingSnooze(
  ReminderCircle circle,
  SharedSnooze? shared,
  DateTime now,
) =>
    shared != null &&
    circle.viewerId != null &&
    shared.byAccountId == circle.viewerId &&
    shared.waitsAt(now);

TaskSnooze taskSnoozeOf(
  ReminderCircle circle,
  SnoozedTask task,
  String subject,
  SharedSnooze shared,
) => TaskSnooze(
  circleId: circle.id,
  task: task,
  subject: subject,
  at: shared.remindAt.toUtc(),
);
