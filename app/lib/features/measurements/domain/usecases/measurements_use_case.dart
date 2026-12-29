import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan_draft.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/domain/repositories/measurements_repository.dart';

class MeasurementsUseCase {
  MeasurementsUseCase(this._repository);

  final MeasurementsRepository _repository;

  Stream<String> get changes => _repository.changes;

  Stream<String> get recorded => _repository.recorded;

  Future<Result<List<MeasurementPlan>, Failure>> plans(String circleId) =>
      _repository.plans(circleId);

  Future<Result<MeasurementPlan, Failure>> createPlan(
    String circleId,
    MeasurementPlanDraft draft,
  ) => _repository.createPlan(circleId, draft);

  Future<Result<MeasurementPlan, Failure>> revisePlan(
    String circleId,
    MeasurementPlan plan,
    MeasurementPlanDraft draft,
  ) => _repository.revisePlan(circleId, plan, draft);

  Future<Result<MeasurementPlan, Failure>> stopPlan(
    String circleId,
    String planId,
  ) => _repository.stopPlan(circleId, planId);

  Future<Result<List<MeasurementOccurrence>, Failure>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  ) => _repository.occurrences(circleId, from, to);

  Future<Result<List<MeasurementReading>, Failure>> readings(
    String circleId,
    DateTime from,
    DateTime to,
  ) => _repository.readings(circleId, from, to);

  Future<Result<DateTime?, Failure>> firstReadingOn(String circleId) =>
      _repository.firstReadingOn(circleId);

  Future<Result<List<MeasurementReading>, Failure>> allReadings(
    String circleId,
  ) => _repository.allReadings(circleId);

  Future<Result<MeasurementReading, Failure>> record(
    String circleId,
    MeasurementReadingDraft draft, {
    MeasurementOccurrence? occurrence,
  }) => _repository.record(circleId, draft, occurrence: occurrence);

  Future<Result<MeasurementReading, Failure>> followUp(
    String circleId,
    String readingId,
  ) => _repository.followUp(circleId, readingId);

  Future<Result<NormalRanges, Failure>> ranges(String circleId) =>
      _repository.ranges(circleId);
}
