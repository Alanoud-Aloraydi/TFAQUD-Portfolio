import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/calendar_sync/data/calendar_event_texts.dart';
import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/data/datasources/event_source.dart';
import 'package:app/features/calendar_sync/data/datasources/event_times.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

class DoseEvents implements EventSource {
  const DoseEvents(this._medications, this._texts);

  final MedicationsUseCase _medications;
  final CalendarEventTexts _texts;

  @override
  CalendarSyncCategory get category => CalendarSyncCategory.doses;

  @override
  Future<DesiredEvents?> read(ReminderCircle circle, DateTime now) async {
    final result = await _medications.getPlans(circle.id);
    final plans = result.tryGetSuccess();
    if (plans == null) return null;
    final DesiredEvents desired = <String, DesiredEvent>{};
    final PatientClock clock = circle.clock;
    for (final plan in plans) {
      if (plan.isPreviousOn(clock.today())) continue;
      final version = plan.version;
      final DateTime from = startOf(clock, version.effectiveFromOn, now);
      for (final MedicationSchedule schedule in version.schedules) {
        // The time is in the key so a moved dose gets a fresh event
        final String key = eventKey(
          circle.id,
          category,
          '${schedule.id}:${schedule.time}',
        );
        final (DateTime, RecurrenceRule Function(RecurrenceEnd))? repeat =
            _repeatOf(schedule, version.startsOn, clock, from);
        if (repeat == null) continue;
        final (DateTime start, ruleUntil) = repeat;
        final DateTime until = untilOf(start, now);
        desired[key] = DesiredEvent(
          title: _texts.dose(circle.id, version.name),
          zone: circle.timeZone,
          note: _texts.doseNote(),
          start: start,
          end: start.add(const Duration(minutes: 15)),
          reminders: const <Duration>[Duration.zero],
          recurrence: ruleUntil(UntilEnd(until)),
          until: until,
        );
      }
    }
    return desired;
  }

  /// The first time and its rule or null when the schedule has no days
  (DateTime, RecurrenceRule Function(RecurrenceEnd))? _repeatOf(
    MedicationSchedule schedule,
    DateTime startsOn,
    PatientClock clock,
    DateTime from,
  ) {
    final String time = schedule.time;
    switch (schedule.repeat) {
      case ScheduleRepeat.monthly:
        final List<int> days = schedule.monthDays.toList()..sort();
        if (days.isEmpty) return null;
        return (
          nextMonthDay(clock, from, time, days),
          (RecurrenceEnd end) => MonthlyRecurrence(daysOfMonth: days, end: end),
        );
      case ScheduleRepeat.interval:
        final int? every = schedule.intervalDays;
        if (every == null || every < 1) return null;
        return (
          nextIntervalDay(clock, from, time, startsOn, every),
          (RecurrenceEnd end) => DailyRecurrence(interval: every, end: end),
        );
      case ScheduleRepeat.weekly:
        return (
          nextWeekday(clock, from, time, schedule.weekdays),
          (RecurrenceEnd end) => WeeklyRecurrence(
            daysOfWeek: schedule.weekdays.map(dayOfWeek).toList(),
            end: end,
          ),
        );
    }
  }
}
