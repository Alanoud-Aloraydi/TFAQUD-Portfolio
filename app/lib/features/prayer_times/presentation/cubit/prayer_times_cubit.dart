import 'dart:async';

import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_city_failure.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/prayer_times/presentation/cubit/prayer_times_midnight.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PrayerTimesCubit extends Cubit<PrayerTimesState> {
  PrayerTimesCubit(this._repository, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now,
      super(const PrayerTimesState());

  final PrayerTimesUseCase _repository;
  final DateTime Function() clock;

  @override
  Future<void> close() async {
    _midnight?.cancel();
    return super.close();
  }

  String? _shownCircleId;

  PatientClock? _shownPatient;

  int _revision = 0;

  Timer? _midnight;

  String? _loadingKey;

  Future<void> _onMidnight() async {
    final String? circleId = _shownCircleId;
    final PatientClock? patient = _shownPatient;
    if (circleId != null && patient != null) {
      await load(circleId, patient.zone);
    }
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final PatientClock? patient = _shownPatient;
    if (patient == null) return;
    final DateTime next = patient.momentOf(
      addDays(patient.today(), 1),
      '00:00',
    );
    _midnight = Timer(next.difference(clock()), () => unawaited(_onMidnight()));
  }

  Future<void> load(
    String circleId,
    String timeZone, {
    bool refresh = false,
  }) async {
    final PatientClock patient = PatientClock(timeZone, clock: clock);
    _shownPatient = patient;
    final DateTime now = patient.now();
    final key = '$circleId:$timeZone:${now.year}-${now.month}-${now.day}';
    if (!refresh && _loadingKey == key) return;
    final PrayerDay? current = state.day;
    final bool sameCircle = _shownCircleId == circleId;
    final bool haveToday =
        sameCircle &&
        current != null &&
        current.timeZone == timeZone &&
        current.date.year == now.year &&
        current.date.month == now.month &&
        current.date.day == now.day;
    if (!refresh && haveToday) return;
    _shownCircleId = circleId;
    final reading = ++_revision;
    _loadingKey = key;
    if (current == null || !sameCircle) emit(const PrayerTimesState());
    final result = await _repository.getToday(circleId);
    if (reading == _revision) _loadingKey = null;
    if (isClosed || reading != _revision) return;
    result.when(
      (day) =>
          emit(PrayerTimesState(status: PrayerTimesStatus.ready, day: day)),
      (failure) {
        final bool cityUnknown = failure is PrayerCityUnknownFailure;
        if (haveToday && !cityUnknown) return;
        emit(
          PrayerTimesState(
            status: cityUnknown
                ? PrayerTimesStatus.cityUnknown
                : PrayerTimesStatus.failure,
            messageKey: failure.messageKey,
          ),
        );
      },
    );
    _scheduleMidnight();
  }

  Future<void> reload() async {
    final String? circleId = _shownCircleId;
    final PatientClock? patient = _shownPatient;
    if (circleId != null && patient != null) {
      await load(circleId, patient.zone, refresh: true);
    }
  }
}
