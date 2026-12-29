import 'package:app/features/medications/data/models/extra_dose_model.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/medication_endpoints.dart';
import 'package:app/core/utils/api_date.dart';
import 'package:app/features/medications/data/models/dose_occurrence_model.dart';
import 'package:app/features/medications/data/models/medication_plan_model.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/extra_dose.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';

abstract interface class BaseMedicationsRemoteDataSource {
  Future<List<MedicationPlanModel>> getPlans(String circleId);
  Future<MedicationPlanModel> getPlan(String circleId, String planId);
  Future<MedicationPlanModel> createPlan(
    String circleId,
    MedicationPlanDraft draft,
  );
  Future<MedicationPlanModel> revisePlan(
    String circleId,
    String planId,
    int expectedVersion,
    MedicationPlanDraft draft,
  );
  Future<MedicationPlanModel> discontinuePlan(String circleId, String planId);
  Future<MedicationPlanModel> cancelPendingPlan(
    String circleId,
    String planId,
    int expectedVersion,
  );
  Future<List<DoseOccurrenceModel>> getOccurrences(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  });
  Future<DoseRecord> recordDose(
    String circleId,
    DoseOccurrence occurrence,
    DoseRecordDraft record,
  );
  Future<ExtraDose> recordExtraDose(String circleId, ExtraDoseDraft draft);
  Future<List<ExtraDose>> getExtraDoses(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  });
}

class MedicationsRemoteDataSource implements BaseMedicationsRemoteDataSource {
  const MedicationsRemoteDataSource(this._client);

  final DioClient _client;

  @override
  Future<List<MedicationPlanModel>> getPlans(String circleId) async {
    final response = await _client.get(
      MedicationEndpoints.medicationPlans(circleId),
    );
    final body = response.data as Map<String, dynamic>;
    final values = body['medication_plans'] as List<dynamic>;
    return values
        .map(
          (item) => MedicationPlanModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<MedicationPlanModel> getPlan(String circleId, String planId) async {
    final response = await _client.get(
      MedicationEndpoints.medicationPlan(circleId, planId),
    );
    return _onePlan(response.data);
  }

  @override
  Future<MedicationPlanModel> createPlan(
    String circleId,
    MedicationPlanDraft draft,
  ) async {
    final response = await _client.post(
      MedicationEndpoints.medicationPlans(circleId),
      data: draft.toJson(),
    );
    return _onePlan(response.data);
  }

  @override
  Future<MedicationPlanModel> revisePlan(
    String circleId,
    String planId,
    int expectedVersion,
    MedicationPlanDraft draft,
  ) async {
    final response = await _client.put(
      MedicationEndpoints.medicationPlan(circleId, planId),
      data: draft.toJson(expectedVersion: expectedVersion),
    );
    return _onePlan(response.data);
  }

  @override
  Future<MedicationPlanModel> discontinuePlan(
    String circleId,
    String planId,
  ) async {
    final response = await _client.post(
      MedicationEndpoints.discontinueMedication(circleId, planId),
    );
    return _onePlan(response.data);
  }

  @override
  Future<MedicationPlanModel> cancelPendingPlan(
    String circleId,
    String planId,
    int expectedVersion,
  ) async {
    final response = await _client.post(
      MedicationEndpoints.cancelPendingMedication(circleId, planId),
      data: {'expected_version_number': expectedVersion},
    );
    return _onePlan(response.data);
  }

  MedicationPlanModel _onePlan(Object? data) {
    final body = data as Map<String, dynamic>;
    return MedicationPlanModel.fromJson(
      body['medication_plan'] as Map<String, dynamic>,
    );
  }

  @override
  Future<List<DoseOccurrenceModel>> getOccurrences(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) async {
    final response = await _client.get(
      MedicationEndpoints.medicationOccurrences(circleId),
      queryParameters: {
        'from': apiDate(from),
        'to': apiDate(to),
        'plan_id': ?planId,
      },
    );
    final body = response.data as Map<String, dynamic>;
    final values = body['medication_occurrences'] as List<dynamic>;
    return values
        .map(
          (item) => DoseOccurrenceModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<DoseRecord> recordDose(
    String circleId,
    DoseOccurrence occurrence,
    DoseRecordDraft record,
  ) async {
    final response = await _client.put(
      MedicationEndpoints.medicationDoseRecord(
        circleId,
        occurrence.scheduleId,
        apiDate(occurrence.scheduledOn),
      ),
      data: record.toJson(),
    );
    final body = response.data as Map<String, dynamic>;
    return DoseRecordModel.fromJson(
      body['medication_dose_record'] as Map<String, dynamic>,
    ).toEntity();
  }

  @override
  Future<ExtraDose> recordExtraDose(
    String circleId,
    ExtraDoseDraft draft,
  ) async {
    final response = await _client.post(
      MedicationEndpoints.medicationExtraDoses(circleId),
      data: extraDoseDraftToJson(draft),
    );
    final body = response.data as Map<String, dynamic>;
    return extraDoseFromJson(
      body['medication_extra_dose'] as Map<String, dynamic>,
    );
  }

  @override
  Future<List<ExtraDose>> getExtraDoses(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) async {
    final response = await _client.get(
      MedicationEndpoints.medicationExtraDoses(circleId),
      queryParameters: {
        'from': apiDate(from),
        'to': apiDate(to),
        'plan_id': ?planId,
      },
    );
    final body = response.data as Map<String, dynamic>;
    return (body['medication_extra_doses'] as List<dynamic>)
        .map((item) => extraDoseFromJson(item as Map<String, dynamic>))
        .toList();
  }
}
