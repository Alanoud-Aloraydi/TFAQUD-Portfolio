import 'dart:async';

import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/measurements/data/datasources/measurement_remote_data_source.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/domain/repositories/measurements_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class MeasurementsRepositoryImpl
    with RepositoryGuard
    implements MeasurementsRepository {
  MeasurementsRepositoryImpl(this._remote);

  final MeasurementRemoteDataSource _remote;

  final StreamController<String> _planChanges =
      StreamController<String>.broadcast();

  final StreamController<String> _recorded =
      StreamController<String>.broadcast();

  @override
  Stream<String> get changes => _planChanges.stream;

  @override
  Stream<String> get recorded => _recorded.stream;

  @override
  Future<Result<List<MeasurementPlan>, Failure>> plans(String circleId) =>
      guard(() => _remote.plans(circleId));

  @override
  Future<Result<MeasurementPlan, Failure>> createPlan(
    String circleId,
    MeasurementPlanDraft draft,
  ) => _savePlan(circleId, () => _remote.createPlan(circleId, draft));

  @override
  Future<Result<MeasurementPlan, Failure>> revisePlan(
    String circleId,
    MeasurementPlan plan,
    MeasurementPlanDraft draft,
  ) => _savePlan(circleId, () => _remote.revisePlan(circleId, plan, draft));

  @override
  Future<Result<MeasurementPlan, Failure>> stopPlan(
    String circleId,
    String planId,
  ) => _savePlan(circleId, () => _remote.stopPlan(circleId, planId));

  Future<Result<MeasurementPlan, Failure>> _savePlan(
    String circleId,
    Future<MeasurementPlan> Function() save,
  ) async {
    final Result<MeasurementPlan, Failure> result = await guard(save);
    if (result.isSuccess()) _planChanges.add(circleId);
    return result;
  }

  @override
  Future<Result<List<MeasurementOccurrence>, Failure>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  ) => guard(() => _remote.occurrences(circleId, from, to));

  @override
  Future<Result<List<MeasurementReading>, Failure>> readings(
    String circleId,
    DateTime from,
    DateTime to,
  ) => guard(() => _remote.readings(circleId, from, to));

  @override
  Future<Result<DateTime?, Failure>> firstReadingOn(String circleId) =>
      guard(() => _remote.firstReadingOn(circleId));

  @override
  Future<Result<List<MeasurementReading>, Failure>> allReadings(
    String circleId,
  ) => guard(() => _remote.allReadings(circleId));

  @override
  Future<Result<MeasurementReading, Failure>> record(
    String circleId,
    MeasurementReadingDraft draft, {
    MeasurementOccurrence? occurrence,
  }) async {
    final Result<MeasurementReading, Failure> result = await guard(
      () => _remote.record(circleId, draft, occurrence: occurrence),
    );
    final Failure? failure = result.tryGetError();
    // Someone else answered or removed the task so the day is read again
    final bool outdated =
        occurrence != null &&
        (failure is ConflictFailure || failure is NotFoundFailure);
    if (failure == null || outdated) _recorded.add(circleId);
    return result;
  }

  @override
  Future<Result<MeasurementReading, Failure>> followUp(
    String circleId,
    String readingId,
  ) => guard(() => _remote.followUp(circleId, readingId));

  @override
  Future<Result<NormalRanges, Failure>> ranges(String circleId) =>
      guard(() => _remote.ranges(circleId));
}
