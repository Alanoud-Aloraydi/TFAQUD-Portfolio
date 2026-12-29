import 'package:app/core/errors/failure.dart';

import 'dart:async';

import 'package:app/core/utils/overdue_window.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_loading.dart';
import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter_bloc/flutter_bloc.dart';

class MeasurementTasksCubit extends Cubit<MeasurementTasksState> {
  MeasurementTasksCubit(this._measurements, [Listenable? photoChanges])
    : _photoChanges = photoChanges,
      super(const MeasurementTasksState()) {
    _photoChanges?.addListener(_onPhotoChanged);
    _subscriptions = [
      _measurements.changes.listen(_onCircleChanged),
      _measurements.recorded.listen(_onCircleChanged),
    ];
  }

  final MeasurementsUseCase _measurements;
  final Listenable? _photoChanges;
  late final List<StreamSubscription<String>> _subscriptions;

  void _onPhotoChanged() => unawaited(reload());

  void _onCircleChanged(String circleId) {
    if (circleId == _readCircleId) unawaited(reload());
  }

  @override
  Future<void> close() async {
    _photoChanges?.removeListener(_onPhotoChanged);
    for (final StreamSubscription<String> item in _subscriptions) {
      await item.cancel();
    }
    return super.close();
  }

  Future<void> load(String circleId, DateTime day, {bool silent = false}) =>
      _loadRange(
        circleId,
        overdueStart(day),
        DateTime(day.year, day.month, day.day + 30),
        silent: silent,
      );

  String? _readCircleId;
  DateTime? _readFrom;
  DateTime? _readTo;

  int _revision = 0;

  final Set<MeasurementOccurrence> _skipping = {};

  Future<void> _loadRange(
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
        MeasurementTasksState(
          status: MeasurementLoadStatus.loading,
          tasks: changedQuery ? const [] : state.tasks,
        ),
      );
    }
    final result = await _measurements.occurrences(circleId, from, to);
    if (isClosed || current != _revision) return;
    emit(
      result.when(
        (tasks) => MeasurementTasksState(
          status: MeasurementLoadStatus.ready,
          tasks: tasks,
        ),
        (Failure failure) => MeasurementTasksState(
          status: keep
              ? MeasurementLoadStatus.ready
              : MeasurementLoadStatus.failure,
          tasks: state.tasks,
          errorKey: keep ? null : failure.messageKey,
        ),
      ),
    );
  }

  Future<void> reload() async {
    if (_readCircleId != null && _readFrom != null && _readTo != null) {
      await _loadRange(_readCircleId!, _readFrom!, _readTo!, silent: true);
    }
  }

  Future<String?> skip(
    MeasurementOccurrence occurrence,
    MeasurementReadingDraft draft,
  ) async {
    final circleId = _readCircleId;
    if (circleId == null || !_skipping.add(occurrence)) return null;
    final result = await _measurements.record(
      circleId,
      draft,
      occurrence: occurrence,
    );
    _skipping.remove(occurrence);
    return result.tryGetError()?.messageKey;
  }
}
