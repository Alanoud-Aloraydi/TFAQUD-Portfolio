import 'package:app/core/errors/failure.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_reading.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_mode_use_case.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_measurement_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:multiple_result/multiple_result.dart';

class SimplifiedMeasurementCubit extends Cubit<SimplifiedMeasurementState> {
  SimplifiedMeasurementCubit(
    this._useCase,
    this._circleId, {
    MeasurementOccurrence? task,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(SimplifiedMeasurementState(task: task));

  final SimplifiedModeUseCase _useCase;
  final String _circleId;
  final DateTime Function() _clock;

  Future<void> load() async {
    emit(
      SimplifiedMeasurementState(
        task: state.task,
        status: SimplifiedMeasurementStatus.ready,
      ),
    );
    final result = await _useCase.recentReadings(_circleId, _clock());
    final List<MeasurementReading>? recent = result.tryGetSuccess();
    if (isClosed || recent == null) return;
    emit(state.copyWith(recent: recent));
  }

  Future<bool> save(SimplifiedReading reading) async {
    if (state.saving || !reading.isValid) return false;
    emit(state.copyWith(saving: true, clearMessage: true));
    final Result<MeasurementReading, Failure> result = await _useCase
        .recordMeasurement(
          _circleId,
          reading.toDraft(_clock()),
          occurrence: state.task,
        );
    if (isClosed) return result.isSuccess();
    final Failure? failure = result.tryGetError();
    emit(
      state.copyWith(
        saving: false,
        messageKey: failure?.messageKey,
        saved: result.tryGetSuccess(),
      ),
    );
    return failure == null;
  }
}

extension SimplifiedReadingDraft on SimplifiedReading {
  MeasurementReadingDraft toDraft(DateTime measuredAt) {
    return MeasurementReadingDraft(
      kind: kind,
      outcome: MeasurementOutcome.read,
      measuredAt: measuredAt,
      valueOne: valueOne,
      valueTwo: valueTwo,
      conditions: conditions,
      otherCondition: note,
    );
  }
}
