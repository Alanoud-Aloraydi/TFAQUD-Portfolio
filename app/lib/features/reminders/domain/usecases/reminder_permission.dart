import 'package:app/core/utils/watched.dart';
import 'package:app/core/storage/key_value_store.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/entities/appointment_lead.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';

class ReminderPermission {
  ReminderPermission(this._phone, this._store);

  static const String _askedKey = 'reminders.permission.asked';
  static const String _onTimeOfferedKey = 'reminders.on_time.offered';

  final PhoneNotifications _phone;
  final KeyValueStore _store;
  final WatchedValue<AppPermission?> _value = WatchedValue<AppPermission?>(
    null,
  );

  final WatchedValue<bool> _onTime = WatchedValue<bool>(true);

  Watched<AppPermission?> get value => _value;

  Watched<bool> get onTime => _onTime;

  Future<AppPermission> read() => ask(request: false);

  Future<AppPermission> ask({required bool request}) async {
    if (request) {
      await _phone.requestPermission();
      await _store.setBool(_askedKey, true);
    }
    _onTime.value = await _phone.comesOnTime();
    final AppPermission answer = await _phone.permission();
    if (answer.usable) await _store.setBool(_askedKey, true);
    final bool asked = await _store.getBool(_askedKey) ?? false;
    // A no that was never asked for is a question still to come
    _value.value = answer == AppPermission.denied && !asked
        ? AppPermission.notAsked
        : answer;
    return _value.value!;
  }

  // True once and only while the phone may hold a reminder back
  Future<bool> offerOnTime() async {
    if (await _phone.comesOnTime()) return false;
    if (!(await _phone.permission()).usable) return false;
    if (await _store.getBool(_onTimeOfferedKey) ?? false) return false;
    await _store.setBool(_onTimeOfferedKey, true);
    return true;
  }

  Future<void> allowOnTime() async {
    await _phone.allowOnTime();
    _onTime.value = await _phone.comesOnTime();
  }
}

DateTime? appointmentAnnouncedAt(PatientClock clock, CareAppointment visit) {
  final DateTime moment = clock.momentOf(visit.scheduledOn, visit.time);
  final DateTime saved = visit.updatedAt.toUtc();
  if (!saved.isAfter(moment.subtract(const Duration(days: 1)))) return null;
  final DateTime at = saved.add(appointmentSavedLead);
  final DateTime soon = moment.subtract(visit.reminderLead);
  final bool soonComes =
      soon.isAfter(at) && soon.difference(at) < const Duration(minutes: 10);
  return at.isBefore(moment) && !soonComes ? at : null;
}

AppointmentLead announcedLead(
  PatientClock clock,
  CareAppointment visit,
  DateTime at,
) => clock.today(at) == scheduleDay(visit.scheduledOn)
    ? AppointmentLead.today
    : AppointmentLead.dayBefore;

DateTime doseMoment(PatientClock clock, DoseOccurrence dose) =>
    clock.momentOf(dose.scheduledOn, dose.time);
