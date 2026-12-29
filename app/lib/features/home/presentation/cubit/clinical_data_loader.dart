import 'dart:async';

import 'package:app/core/utils/overdue_window.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_cubit.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_readings_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_cubit.dart';
import 'package:app/features/medications/presentation/cubit/medication_occurrences_cubit.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/prayer_times/presentation/cubit/prayer_times_cubit.dart';

class ClinicalDataLoader {
  ClinicalDataLoader({
    required this.medications,
    required this.measurementPlans,
    required this.appointments,
    required this.measurementTasks,
    required this.measurementReadings,
    required this.occurrences,
    required this.prayers,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const int todayTab = 0;
  static const int circleTab = 3;

  final MedicationsCubit medications;
  final MeasurementPlansCubit measurementPlans;
  final AppointmentsCubit appointments;
  final MeasurementTasksCubit measurementTasks;
  final MeasurementReadingsCubit measurementReadings;
  final MedicationOccurrencesCubit occurrences;
  final PrayerTimesCubit prayers;
  final DateTime Function() _clock;

  final MidnightTimer _midnight = MidnightTimer();

  (String, String)? _shown;
  bool _prayersStale = false;

  void show(CareCircleSummary circle) {
    final (String, String) shown = (circle.id, circle.timeZone);
    if (shown == _shown) return;
    _shown = shown;
    unawaited(_load(circle));
  }

  Future<void> reload(CareCircleSummary circle) => _load(circle, quiet: true);

  // The day changes at the patient's midnight so everything is read again then
  Future<void> _load(CareCircleSummary circle, {bool quiet = false}) {
    _midnight.schedule(circle, _clock, () => unawaited(_load(circle)));
    return _readAll(circle, quiet: quiet);
  }

  Future<void> _readAll(CareCircleSummary circle, {required bool quiet}) {
    final String id = circle.id;
    final DateTime today = circle.clock.today();
    final window = occurrenceWindow(today);
    return Future.wait(<Future<void>>[
      medications.load(id, silent: quiet),
      measurementPlans.load(id, silent: quiet),
      appointments.load(id, silent: quiet),
      measurementTasks.load(id, today, silent: quiet),
      measurementReadings.load(id, today, today, silent: quiet),
      occurrences.load(id, window.from, window.to, silent: quiet),
      prayers.load(id, circle.timeZone, refresh: quiet),
    ]);
  }

  void tabChanged(int from, int to, CareCircleSummary? circle) {
    if (from == circleTab) _prayersStale = true;
    if (to == todayTab && _prayersStale && circle != null) {
      _prayersStale = false;
      unawaited(prayers.load(circle.id, circle.timeZone, refresh: true));
    }
  }

  void dispose() {
    _midnight.dispose();
  }
}

({DateTime from, DateTime to}) occurrenceWindow(DateTime today) =>
    (from: overdueStart(today), to: addDays(today, 30));

class MidnightTimer {
  Timer? _timer;
  bool _disposed = false;

  void schedule(
    CareCircleSummary circle,
    DateTime Function() clock,
    void Function() fire,
  ) {
    final DateTime today = circle.clock.today();
    _timer?.cancel();
    final DateTime midnight = circle.clock.momentOf(addDays(today, 1), '00:00');
    _timer = Timer(midnight.difference(clock()), () {
      if (!_disposed) fire();
    });
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
