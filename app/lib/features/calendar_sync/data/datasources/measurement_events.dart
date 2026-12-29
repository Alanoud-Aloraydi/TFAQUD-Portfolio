import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/calendar_sync/data/calendar_event_texts.dart';
import 'package:app/features/calendar_sync/data/datasources/desired_event.dart';
import 'package:app/features/calendar_sync/data/datasources/event_keys.dart';
import 'package:app/features/calendar_sync/data/datasources/event_source.dart';
import 'package:app/features/calendar_sync/data/datasources/event_times.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

class MeasurementEvents implements EventSource {
  const MeasurementEvents(this._measurements, this._texts);

  final MeasurementsUseCase _measurements;
  final CalendarEventTexts _texts;

  @override
  CalendarSyncCategory get category => CalendarSyncCategory.measurements;

  @override
  Future<DesiredEvents?> read(ReminderCircle circle, DateTime now) async {
    final result = await _measurements.plans(circle.id);
    final List<MeasurementPlan>? plans = result.tryGetSuccess();
    if (plans == null) return null;
    final DesiredEvents desired = <String, DesiredEvent>{};
    final PatientClock clock = circle.clock;
    for (final plan in plans) {
      if (plan.stoppedAt != null) continue;
      final version = plan.version;
      final DateTime from = startOf(clock, version.effectiveFromOn, now);
      final List<MeasurementTime> readings = version.readingTimes;
      for (int index = 0; index < readings.length; index++) {
        final DateTime start = nextWeekday(
          clock,
          from,
          readings[index].time,
          version.weekdays,
        );
        desired[eventKey(
          circle.id,
          category,
          '${version.id}:$index:${readings[index].time}',
        )] = DesiredEvent(
          title: _texts.measurement(circle.id, plan.kind),
          zone: circle.timeZone,
          start: start,
          end: start.add(const Duration(minutes: 15)),
          reminders: const <Duration>[Duration.zero],
          recurrence: WeeklyRecurrence(
            daysOfWeek: version.weekdays.map(dayOfWeek).toList(),
            end: UntilEnd(untilOf(start, now)),
          ),
          until: untilOf(start, now),
        );
      }
    }
    return desired;
  }
}
