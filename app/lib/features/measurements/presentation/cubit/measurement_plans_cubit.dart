import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/errors/network_failures.dart';

import 'dart:async';

import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_loading.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_loading.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MeasurementPlansCubit extends Cubit<MeasurementPlansState> {
  MeasurementPlansCubit(this._measurements)
    : super(const MeasurementPlansState()) {
    _changes = _measurements.changes.listen((circleId) {
      if (circleId == _readCircleId) unawaited(load(circleId, silent: true));
    });
  }

  final MeasurementsUseCase _measurements;
  late final StreamSubscription<String> _changes;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  String? _readCircleId;

  int _revision = 0;

  bool _writing = false;

  Future<void> load(String circleId, {bool silent = false}) async {
    final changedCircle = _readCircleId != circleId;
    _readCircleId = circleId;
    final int current = ++_revision;
    final bool keep =
        silent && !changedCircle && state.status == MeasurementLoadStatus.ready;
    if (!keep) {
      emit(
        MeasurementPlansState(
          status: MeasurementLoadStatus.loading,
          plans: changedCircle ? const [] : state.plans,
        ),
      );
    }
    final result = await _measurements.plans(circleId);
    if (isClosed || current != _revision) return;
    emit(
      result.when(
        (plans) => MeasurementPlansState(
          status: MeasurementLoadStatus.ready,
          plans: plans,
        ),
        (Failure failure) => MeasurementPlansState(
          status: keep
              ? MeasurementLoadStatus.ready
              : MeasurementLoadStatus.failure,
          plans: state.plans,
          errorKey: keep ? null : failure.messageKey,
        ),
      ),
    );
  }

  Future<String?> create(MeasurementPlanDraft draft) =>
      _write((circleId) => _measurements.createPlan(circleId, draft));

  Future<String?> revise(MeasurementPlan plan, MeasurementPlanDraft draft) =>
      _write((circleId) => _measurements.revisePlan(circleId, plan, draft));

  Future<String?> stop(MeasurementPlan plan) =>
      _write((circleId) => _measurements.stopPlan(circleId, plan.id));

  Future<String?> _write(
    Future<Result<MeasurementPlan, Failure>> Function(String circleId)
    operation,
  ) async {
    final circleId = _readCircleId;
    if (circleId == null || _writing) return null;
    _writing = true;
    final Failure? failure = (await operation(circleId)).tryGetError();
    _writing = false;
    if (!isClosed &&
        (failure is ConflictFailure || failure is NotFoundFailure)) {
      unawaited(load(circleId));
    }
    return failure?.messageKey;
  }
}
