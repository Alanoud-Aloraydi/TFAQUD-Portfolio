import 'dart:async';

import 'package:app/core/storage/key_value_store.dart';
import 'package:app/core/utils/watched.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/reminder_texts.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/repositories/snooze_store.dart';
import 'package:app/features/reminders/domain/usecases/reminder_permission.dart';
import 'package:app/features/reminders/domain/usecases/reminder_reading.dart';
import 'package:app/features/reminders/domain/usecases/reminder_snoozer.dart';
import 'package:app/features/reminders/domain/usecases/reminder_sync.dart';
import 'package:app/features/reminders/domain/usecases/reminders_enabled.dart';
import 'package:app/features/reminders/domain/usecases/server_reminders.dart';
import 'package:app/features/reminders/domain/usecases/snooze_ledger.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/snoozes/domain/repositories/snooze_sharing.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';

export 'package:app/features/reminders/domain/entities/reminder_circle.dart';
export 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
export 'package:app/features/reminders/domain/usecases/reminder_plan.dart';
export 'package:app/features/reminders/domain/entities/reminder_payloads.dart';

// Keeps the phone reminding of the doses the readings and the visits
class DoseReminders implements TaskSnoozer {
  DoseReminders(
    MedicationsUseCase medications,
    this._phone, {
    required ReminderTexts texts,
    required KeyValueStore store,
    required SnoozeStore snoozeStore,
    MeasurementsUseCase? measurements,
    AppointmentsUseCase? appointments,
    SnoozeSharing? sharing,
    DateTime Function()? clock,
  }) : enabled = RemindersEnabled(store),
       server = ServerReminders(store),
       _permission = ReminderPermission(_phone, store),
       _ledger = SnoozeLedger(clock ?? DateTime.now, snoozeStore) {
    _sync = ReminderSync(
      sources: ReminderSources(
        medications,
        measurements: measurements,
        appointments: appointments,
      ),
      phone: _phone,
      permission: _permission,
      ledger: _ledger,
      enabled: enabled,
      texts: texts,
      fromServer: () => server.on.value,
    );
    _snoozer = ReminderSnoozer(
      ledger: _ledger,
      phone: _phone,
      permission: _permission,
      enabled: enabled,
      texts: texts,
      circles: () => _sync.circles,
      sharing: sharing,
    );
    for (final Stream<Object?>? changes in <Stream<Object?>?>[
      medications.changes,
      measurements?.changes,
      measurements?.recorded,
      appointments?.changes,
      enabled.on.changes,
      server.on.changes,
      // Set again at the exact minute once the phone allows it
      _permission.onTime.changes.where((bool onTime) => onTime),
    ]) {
      changes?.listen((_) => unawaited(refresh()));
    }
    unawaited(server.read());
    unawaited(enabled.read());
  }

  final PhoneNotifications _phone;
  final RemindersEnabled enabled;
  final ServerReminders server;
  final ReminderPermission _permission;
  final SnoozeLedger _ledger;
  late final ReminderSync _sync;
  late final ReminderSnoozer _snoozer;

  Future<void> sync(List<ReminderCircle> circles) => _sync.sync(circles);

  Future<void> refresh() => _sync.refresh();

  Future<void> clear() async {
    await _sync.clear();
    await server.set(false);
  }

  Watched<AppPermission?> get allowed => _permission.value;

  Watched<bool> get onTime => _permission.onTime;

  Future<AppPermission> refreshPermission() => _permission.read();

  // Puts the phone's own question which iOS shows only the first time
  Future<AppPermission> requestPermission() => _permission.ask(request: true);

  @override
  Watched<Map<String, TaskSnooze>> get snoozes {
    unawaited(_ledger.read());
    return _ledger.published;
  }

  @override
  Future<bool> canRemindLater() => _snoozer.allowed(ask: false);

  @override
  Future<bool> offerOnTime() => _permission.offerOnTime();

  @override
  Future<void> allowOnTime() => _permission.allowOnTime();

  @override
  Future<bool> snooze(SnoozableTask task, Duration after) =>
      _snoozer.snooze(task, after);

  Stream<String> get taps => _phone.taps;

  // The tap that opened the app which is given once
  String? takeLaunchTap() => _phone.takeLaunchTap();

  Future<bool> snoozeTap(String tap) => _snoozer.snoozeTap(tap);
}
