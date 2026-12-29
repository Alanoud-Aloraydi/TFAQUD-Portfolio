import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/data/models/measurement_reading_draft_model.dart';
import 'package:app/features/measurements/data/models/measurement_plan_draft_model.dart';
import 'package:app/features/measurements/data/models/measurement_occurrence_model.dart';
import 'package:app/features/measurements/data/models/measurement_plan_model.dart';
import 'package:app/features/measurements/data/models/normal_range_model.dart';
import 'package:app/features/measurements/data/models/measurement_reading_model.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/measurement_endpoints.dart';
import 'package:app/core/utils/api_date.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';

class MeasurementRemoteDataSource {
  MeasurementRemoteDataSource(this.client);

  final DioClient client;

  Future<List<MeasurementPlan>> plans(String circleId) async {
    final response = await client.get(
      MeasurementEndpoints.measurementPlans(circleId),
    );
    final values =
        (response.data as Map<String, dynamic>)['measurement_plans']
            as List<dynamic>;
    return knownMeasurementItems(values, MeasurementPlanModel.fromJson);
  }

  // The server refuses a second active plan of one kind
  Future<MeasurementPlan> createPlan(
    String circleId,
    MeasurementPlanDraft draft,
  ) async {
    final response = await client.post(
      MeasurementEndpoints.measurementPlans(circleId),
      data: draft.toJson(),
    );
    return _plan(response.data);
  }

  Future<MeasurementPlan> revisePlan(
    String circleId,
    MeasurementPlan plan,
    MeasurementPlanDraft draft,
  ) async {
    final response = await client.put(
      MeasurementEndpoints.measurementPlan(circleId, plan.id),
      data: draft.toJson(
        expectedVersion: (plan.pendingVersion ?? plan.version).number,
      ),
    );
    return _plan(response.data);
  }

  Future<MeasurementPlan> stopPlan(String circleId, String planId) async {
    final response = await client.post(
      MeasurementEndpoints.stopMeasurementPlan(circleId, planId),
    );
    return _plan(response.data);
  }

  static MeasurementPlan _plan(Object? data) => MeasurementPlanModel.fromJson(
    (data as Map<String, dynamic>)['measurement_plan'] as Map<String, dynamic>,
  );

  Future<List<MeasurementOccurrence>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  ) async {
    final response = await client.get(
      MeasurementEndpoints.measurementOccurrences(circleId),
      queryParameters: {'from': apiDate(from), 'to': apiDate(to)},
    );
    final values =
        (response.data as Map<String, dynamic>)['measurement_occurrences']
            as List<dynamic>;
    return linkNextTasks(
      knownMeasurementItems(values, MeasurementOccurrenceModel.fromJson),
    );
  }

  Future<List<MeasurementReading>> readings(
    String circleId,
    DateTime from,
    DateTime to,
  ) async {
    final response = await client.get(
      MeasurementEndpoints.measurementReadings(circleId),
      queryParameters: {'from': apiDate(from), 'to': apiDate(to)},
    );
    final values =
        (response.data as Map<String, dynamic>)['measurement_readings']
            as List<dynamic>;
    return knownMeasurementItems(values, MeasurementReadingModel.fromJson);
  }

  Future<DateTime?> firstReadingOn(String circleId) async {
    final response = await client.get(
      MeasurementEndpoints.measurementFirstReading(circleId),
    );
    final Object? day =
        (response.data as Map<String, dynamic>)['first_reading_on'];
    return day is String ? DateTime.tryParse(day) : null;
  }

  Future<List<MeasurementReading>> allReadings(String circleId) async {
    final response = await client.get(
      MeasurementEndpoints.measurementReadingsExport(circleId),
    );
    final values =
        (response.data as Map<String, dynamic>)['measurement_readings']
            as List<dynamic>;
    return knownMeasurementItems(values, MeasurementReadingModel.fromJson);
  }

  Future<MeasurementReading> record(
    String circleId,
    MeasurementReadingDraft draft, {
    MeasurementOccurrence? occurrence,
  }) async {
    final response = occurrence == null
        ? await client.post(
            MeasurementEndpoints.measurementReadings(circleId),
            data: draft.toJson(),
          )
        : await client.put(
            MeasurementEndpoints.measurementRecord(
              circleId,
              occurrence.versionId,
              apiDate(occurrence.scheduledOn),
              time: occurrence.time,
            ),
            data: draft.toJson(),
          );
    return MeasurementReadingModel.fromJson(
      (response.data as Map<String, dynamic>)['measurement_reading']
          as Map<String, dynamic>,
    );
  }

  Future<MeasurementReading> followUp(String circleId, String readingId) async {
    final response = await client.post(
      MeasurementEndpoints.measurementFollowUp(circleId, readingId),
    );
    return MeasurementReadingModel.fromJson(
      (response.data as Map<String, dynamic>)['measurement_reading']
          as Map<String, dynamic>,
    );
  }

  Future<NormalRanges> ranges(String circleId) async {
    final response = await client.get(
      MeasurementEndpoints.measurementRanges(circleId),
    );
    return NormalRangesModel.fromJson(
      (response.data as Map<String, dynamic>)['measurement_ranges']
          as Map<String, dynamic>,
    );
  }
}
