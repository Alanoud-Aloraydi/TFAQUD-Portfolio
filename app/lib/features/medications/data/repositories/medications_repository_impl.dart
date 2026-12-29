import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/extra_dose.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/medications/data/datasources/medications_remote_data_source.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/repositories/medications_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class MedicationsRepositoryImpl
    with RepositoryGuard
    implements MedicationsRepository {
  const MedicationsRepositoryImpl(this._remote);

  final BaseMedicationsRemoteDataSource _remote;

  @override
  Future<Result<List<MedicationPlan>, Failure>> getPlans(String circleId) =>
      guard(() async {
        final models = await _remote.getPlans(circleId);
        return models.map((model) => model.toEntity()).toList();
      });

  @override
  Future<Result<MedicationPlan, Failure>> getPlan(
    String circleId,
    String planId,
  ) => guard(() async {
    final model = await _remote.getPlan(circleId, planId);
    return model.toEntity();
  });

  @override
  Future<Result<MedicationPlan, Failure>> createPlan(
    String circleId,
    MedicationPlanDraft draft,
  ) => guard(() async {
    final model = await _remote.createPlan(circleId, draft);
    return model.toEntity();
  });

  @override
  Future<Result<MedicationPlan, Failure>> revisePlan(
    String circleId,
    String planId,
    int expectedVersion,
    MedicationPlanDraft draft,
  ) => guard(() async {
    final model = await _remote.revisePlan(
      circleId,
      planId,
      expectedVersion,
      draft,
    );
    return model.toEntity();
  });

  @override
  Future<Result<MedicationPlan, Failure>> discontinuePlan(
    String circleId,
    String planId,
  ) => guard(() async {
    final model = await _remote.discontinuePlan(circleId, planId);
    return model.toEntity();
  });

  @override
  Future<Result<MedicationPlan, Failure>> cancelPendingPlan(
    String circleId,
    String planId,
    int expectedVersion,
  ) => guard(() async {
    final model = await _remote.cancelPendingPlan(
      circleId,
      planId,
      expectedVersion,
    );
    return model.toEntity();
  });

  @override
  Future<Result<List<DoseOccurrence>, Failure>> getOccurrences(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) => guard(() async {
    final models = await _remote.getOccurrences(
      circleId,
      from,
      to,
      planId: planId,
    );
    return models.map((model) => model.toEntity()).toList();
  });

  @override
  Future<Result<DoseRecord, Failure>> recordDose(
    String circleId,
    DoseOccurrence occurrence,
    DoseRecordDraft record,
  ) => guard(() => _remote.recordDose(circleId, occurrence, record));

  @override
  Future<Result<ExtraDose, Failure>> recordExtraDose(
    String circleId,
    ExtraDoseDraft draft,
  ) => guard(() => _remote.recordExtraDose(circleId, draft));

  @override
  Future<Result<List<ExtraDose>, Failure>> getExtraDoses(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) => guard(() => _remote.getExtraDoses(circleId, from, to, planId: planId));
}
