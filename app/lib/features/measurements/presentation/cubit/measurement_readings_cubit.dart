import 'package:app/core/errors/failure.dart';

import 'dart:async';

import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_readings_loading.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_loading.dart';
import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter_bloc/flutter_bloc.dart';

class MeasurementReadingsCubit extends Cubit<MeasurementReadingsState> {
  MeasurementReadingsCubit(this._measurements, [Listenable? photoChanges])
    : _photoChanges = photoChanges,
      super(const MeasurementReadingsState()) {
    _photoChanges?.addListener(_onPhotoChanged);
    _recorded = _measurements.recorded.listen((circleId) {
      if (circleId == _readCircleId) unawaited(reload());
    });
  }

  final MeasurementsUseCase _measurements;

  final Listenable? _photoChanges;
  late final StreamSubscription<String> _recorded;

  void _onPhotoChanged() => unawaited(reload());

  @override
  Future<void> close() async {
    _photoChanges?.removeListener(_onPhotoChanged);
    await _recorded.cancel();
    return super.close();
  }

  String? _readCircleId;
  DateTime? _readFrom;
  DateTime? _readTo;

  String? get circleId => _readCircleId;

  String? _firstDayCircleId;

  int _revision = 0;

  bool _writing = false;

  Future<void> load(
    String circleId,
    DateTime from,
    DateTime to, {
    bool silent = false,
  }) async {
    final changedQuery =
        _readCircleId != circleId || _readFrom != from || _readTo != to;
    _readCircleId = circleId;
    _readFrom = from;
    _readTo = to;
    final int current = ++_revision;
    final bool keep =
        silent && !changedQuery && state.status == MeasurementLoadStatus.ready;
    if (!keep) {
      emit(
        state.withReadings(
          MeasurementLoadStatus.loading,
          changedQuery ? const [] : state.readings,
        ),
      );
    }
    final result = await _measurements.readings(circleId, from, to);
    if (isClosed || current != _revision) return;
    emit(
      result.when(
        (readings) => state.withReadings(MeasurementLoadStatus.ready, readings),
        (Failure failure) => state.withReadings(
          keep ? MeasurementLoadStatus.ready : MeasurementLoadStatus.failure,
          state.readings,
          errorKey: keep ? null : failure.messageKey,
        ),
      ),
    );
  }

  Future<void> reload() async {
    if (_readCircleId != null && _readFrom != null && _readTo != null) {
      await load(_readCircleId!, _readFrom!, _readTo!, silent: true);
    }
  }

  // A time still to come on the patient's clock is refused
  Future<String?> record(
    MeasurementReadingDraft draft, {
    required PatientClock clock,
    MeasurementOccurrence? occurrence,
  }) async {
    final circleId = _readCircleId;
    if (circleId == null || _writing) return null;
    final DateTime? measuredAt = draft.measuredAt;
    if (measuredAt != null && clock.wallTime(measuredAt).isAfter(clock.now())) {
      return 'measurements.future_reading';
    }
    _writing = true;
    final result = await _measurements.record(
      circleId,
      draft,
      occurrence: occurrence,
    );
    _writing = false;
    if (result.tryGetSuccess() case final reading?) _show(reading, clock);
    return result.tryGetError()?.messageKey;
  }

  // Only a reading of the days on screen joins the list
  void _show(MeasurementReading reading, PatientClock clock) {
    final day = reading.measuredAt == null
        ? reading.scheduledOn
        : clock.today(reading.measuredAt);
    final from = _readFrom;
    final to = _readTo;
    if (isClosed ||
        day == null ||
        from == null ||
        to == null ||
        day.isBefore(from) ||
        day.isAfter(to)) {
      return;
    }
    emit(
      state.withReadings(MeasurementLoadStatus.ready, [
        reading,
        ...state.readings,
      ]),
    );
  }

  Future<String?> followUp(MeasurementReading reading) async {
    final circleId = _readCircleId;
    if (circleId == null || _writing) return null;
    _writing = true;
    final result = await _measurements.followUp(circleId, reading.id);
    _writing = false;
    if (!isClosed && result.isSuccess()) unawaited(reload());
    return result.tryGetError()?.messageKey;
  }

  Future<void> loadFirstDay(String circleId) async {
    _firstDayCircleId = circleId;
    emit(state.withFirstDay(null));
    final result = await _measurements.firstReadingOn(circleId);
    if (isClosed || circleId != _firstDayCircleId) return;
    emit(state.withFirstDay(result.tryGetSuccess(), failed: result.isError()));
  }
}
