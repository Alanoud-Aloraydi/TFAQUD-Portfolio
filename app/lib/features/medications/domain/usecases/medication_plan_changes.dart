import 'package:app/core/errors/failure.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:multiple_result/multiple_result.dart';

class MedicationPlanChanges {
  const MedicationPlanChanges(this._medications);

  final MedicationsUseCase _medications;

  Future<Result<List<MedicationPlan>, Failure>> read(
    String circleId,
    String? planId,
  ) async {
    if (planId == null) return _medications.getPlans(circleId);
    final result = await _medications.getPlan(circleId, planId);
    final MedicationPlan? plan = result.tryGetSuccess();
    return plan == null ? Error(result.tryGetError()!) : Success([plan]);
  }

  // A plan with a change waiting is revised from the waiting version
  Future<Result<MedicationPlan, Failure>> revise(
    String circleId,
    MedicationPlan plan,
    MedicationPlanDraft draft,
  ) => _medications.revisePlan(
    circleId,
    plan.id,
    (plan.pendingVersion ?? plan.version).number,
    draft,
  );

  // Null when no change is waiting
  Future<Result<MedicationPlan, Failure>>? cancelPending(
    String circleId,
    MedicationPlan plan,
  ) {
    final pending = plan.pendingVersion;
    if (pending == null) return null;
    return _medications.cancelPendingPlan(circleId, plan.id, pending.number);
  }

  List<MedicationPlan> replace(
    List<MedicationPlan> plans,
    MedicationPlan changed,
  ) => [
    for (final plan in plans)
      if (plan.id == changed.id) changed else plan,
  ];
}
