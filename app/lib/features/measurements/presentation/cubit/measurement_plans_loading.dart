import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_loading.dart';
import 'package:equatable/equatable.dart';

class MeasurementPlansState extends Equatable {
  const MeasurementPlansState({
    this.status = MeasurementLoadStatus.initial,
    this.plans = const [],
    this.errorKey,
  });

  final MeasurementLoadStatus status;
  final List<MeasurementPlan> plans;
  final String? errorKey;

  // A stopped plan is never edited
  MeasurementPlan? active(bool Function(MeasurementPlan plan) test) => plans
      .where((MeasurementPlan plan) => plan.stoppedAt == null && test(plan))
      .firstOrNull;

  @override
  List<Object?> get props => [status, plans, errorKey];
}
