import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan_draft.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';

abstract class MeasurementsRepository {
  Stream<String> get changes;

  Stream<String> get recorded;

  Future<Result<List<MeasurementPlan>, Failure>> plans(String circleId);

  Future<Result<MeasurementPlan, Failure>> createPlan(
    String circleId,
    MeasurementPlanDraft draft,
  );

  Future<Result<MeasurementPlan, Failure>> revisePlan(
    String circleId,
    MeasurementPlan plan,
    MeasurementPlanDraft draft,
  );

  Future<Result<MeasurementPlan, Failure>> stopPlan(
    String circleId,
    String planId,
  );

  Future<Result<List<MeasurementOccurrence>, Failure>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  );

  Future<Result<List<MeasurementReading>, Failure>> readings(
    String circleId,
    DateTime from,
    DateTime to,
  );

  Future<Result<DateTime?, Failure>> firstReadingOn(String circleId);

  Future<Result<List<MeasurementReading>, Failure>> allReadings(
    String circleId,
  );

  Future<Result<MeasurementReading, Failure>> record(
    String circleId,
    MeasurementReadingDraft draft, {
    MeasurementOccurrence? occurrence,
  });

  Future<Result<MeasurementReading, Failure>> followUp(
    String circleId,
    String readingId,
  );

  Future<Result<NormalRanges, Failure>> ranges(String circleId);
}
