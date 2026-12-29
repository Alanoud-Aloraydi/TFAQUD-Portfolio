import 'package:app/core/errors/failure.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Saving a reading never waits for them: the server judges it either way
class MeasurementRangesCubit extends Cubit<MeasurementRangesState> {
  MeasurementRangesCubit(this._measurements)
    : super(const MeasurementRangesState());

  final MeasurementsUseCase _measurements;

  Future<void> load(String circleId, {bool quiet = false}) async {
    if (!quiet || state.ranges == null) emit(const MeasurementRangesState());
    final result = await _measurements.ranges(circleId);
    if (isClosed) return;
    emit(
      result.when(
        (NormalRanges ranges) =>
            MeasurementRangesState(loading: false, ranges: ranges),
        (Failure failure) => MeasurementRangesState(
          loading: false,
          errorKey: failure.messageKey,
        ),
      ),
    );
  }
}

class MeasurementRangesState extends Equatable {
  const MeasurementRangesState({
    this.loading = true,
    this.ranges,
    this.errorKey,
  });

  final bool loading;

  final NormalRanges? ranges;
  final String? errorKey;

  @override
  List<Object?> get props => [loading, ranges, errorKey];
}
