import 'package:app/features/measurements/domain/entities/measurement_plan_draft.dart';
import 'package:app/core/constants/plan_limits.dart';
import 'package:app/features/measurements/domain/entities/measurement_conditions.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:flutter/material.dart';
import 'package:app/features/measurements/presentation/cubit/plan_schedule_draft.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';

/// What the measurement plan form holds and the rules it is checked by
class MeasurementPlanFormData extends ChangeNotifier {
  MeasurementPlanFormData(this._today)
    : _schedules = <MeasurementKind, PlanScheduleDraft>{
        MeasurementKind.glucose: PlanScheduleDraft(<PlanReadingDraft>[
          PlanReadingDraft(const TimeOfDay(hour: 7, minute: 30), 'fasting'),
        ], _today),
        MeasurementKind.bp: PlanScheduleDraft(<PlanReadingDraft>[
          PlanReadingDraft(const TimeOfDay(hour: 8, minute: 0), 'morning'),
        ], _today),
      };

  // The errors shown beside a field of the form
  static const Set<String> _fieldErrors = <String>{
    'measurements.days_required',
    'measurements.times_repeat',
  };
  static const int _lastMinute = 23 * 60;
  static const int _nextReadingAfter = 180;

  final DateTime _today;
  final Map<MeasurementKind, PlanScheduleDraft> _schedules;
  MeasurementKind kind = MeasurementKind.glucose;
  String? errorKey;
  bool missedAfterChecked = false;
  bool _filled = false;

  PlanScheduleDraft get schedule => _schedules[kind]!;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  // An answer to a field takes its error away
  void answer(VoidCallback change) => update(() {
    change();
    errorKey = null;
  });

  // False when the error belongs to no field here
  bool refuse(String key) {
    if (!_fieldErrors.contains(key)) return false;
    update(() => errorKey = key);
    return true;
  }

  void fill(MeasurementPlan plan) {
    if (_filled) return;
    _filled = true;
    final MeasurementVersion version = plan.pendingVersion ?? plan.version;
    kind = plan.kind;
    schedule
      ..readings.clear()
      ..readings.addAll(<PlanReadingDraft>[
        for (final MeasurementTime item in version.readingTimes)
          PlanReadingDraft(_parseTime(item.time), item.measurementState),
      ])
      ..start = version.effectiveFromOn.isAfter(_today)
          ? version.effectiveFromOn
          : _today
      ..days.clear()
      ..days.addAll(version.weekdays)
      ..missedAfter = version.missedAfterMinutes;
  }

  static TimeOfDay _parseTime(String value) {
    final List<String> parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  void addReading() {
    final TimeOfDay last = schedule.readings.last.time;
    final int next = last.hour * 60 + last.minute + _nextReadingAfter;
    final int minutes = next > _lastMinute ? _lastMinute : next;
    final Set<String> used = <String>{
      for (final item in schedule.readings) ?item.measurementState,
    };
    final String? meal = MeasurementConditions.planStates(kind)
        .where((String value) => !used.contains(value))
        .firstOrNull;
    answer(
      () => schedule.readings.add(
        PlanReadingDraft(
          TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
          meal,
        ),
      ),
    );
  }

  bool isReady() {
    if (schedule.days.isEmpty) return !refuse('measurements.days_required');
    if (!PlanLimits.isValidMissedAfter(schedule.missedAfter)) {
      update(() => missedAfterChecked = true);
      return false;
    }
    final Set<String> times = <String>{
      for (final item in schedule.readings) item.clock,
    };
    if (times.length != schedule.readings.length) {
      return !refuse('measurements.times_repeat');
    }
    update(() => errorKey = null);
    return true;
  }

  MeasurementPlanDraft get draft => MeasurementPlanDraft(
    kind: kind,
    times: <MeasurementTime>[
      for (final item
          in schedule.readings.toList()
            ..sort((a, b) => a.clock.compareTo(b.clock)))
        MeasurementTime(
          time: item.clock,
          measurementState: item.measurementState,
        ),
    ],
    weekdays: schedule.days.toList()..sort(),
    startsOn: schedule.start,
    missedAfterMinutes: schedule.missedAfter!,
  );
}
