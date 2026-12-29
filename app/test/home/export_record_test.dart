import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/visit_paper.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:app/features/appointments/domain/repositories/visits_repository.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/domain/usecases/visits_use_case.dart';
import 'package:app/features/home/domain/entities/export_period.dart';
import 'package:app/features/home/domain/entities/record_export_data.dart';
import 'package:app/features/home/domain/entities/record_export_failure.dart';
import 'package:app/features/home/domain/repositories/record_exporter.dart';
import 'package:app/features/home/domain/usecases/export_record.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/domain/repositories/measurements_repository.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/extra_dose.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/repositories/medications_repository.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

void main() {
  group('ExportRecord', () {
    late _Medications medications;
    late _Measurements measurements;
    late _Visits visits;
    late ExportRecord export;

    setUp(() {
      medications = _Medications();
      measurements = _Measurements();
      visits = _Visits();
      export = ExportRecord(
        MedicationsUseCase(medications),
        MeasurementsUseCase(measurements),
        AppointmentsUseCase(_Appointments()),
        VisitsUseCase(visits),
        _Exporter(),
      );
    });

    Future<Result<RecordExportData, Failure>> collect({
      RecordExportOptions options = const RecordExportOptions(),
      DateTime? end,
    }) => export.collect(
      circleId: 'circle-1',
      options: options,
      period: ExportPeriod(DateTime(2026, 10), end ?? DateTime(2026, 10, 31)),
      clock: PatientClock('Asia/Riyadh'),
      plans: const <MedicationPlan>[],
      medicalFile: null,
    );

    test('a long period is asked for a month at a time', () async {
      await collect(end: DateTime(2026, 12, 15));

      expect(medications.asked, <(DateTime, DateTime)>[
        (DateTime(2026, 10), DateTime(2026, 11)),
        (DateTime(2026, 11, 2), DateTime(2026, 12, 3)),
        (DateTime(2026, 12, 4), DateTime(2026, 12, 15)),
      ]);
    });

    test('only what happened in the period is kept', () async {
      final RecordExportData data = (await collect()).tryGetSuccess()!;

      expect(data.readings.map((item) => item.id), <String>['inside']);
      expect(data.appointments.map((item) => item.id), <String>[
        'attended',
        'waiting',
      ]);
    });

    test('a paper is read for attended visits only', () async {
      final RecordExportData data = (await collect()).tryGetSuccess()!;

      expect(visits.asked, <String>['attended']);
      expect(data.visits.keys, <String>['attended']);
    });

    test('a section the person left out is never asked for', () async {
      await collect(
        options: const RecordExportOptions(
          medications: false,
          appointments: false,
        ),
      );

      expect(medications.asked, isEmpty);
      expect(visits.asked, isEmpty);
    });

    test('one read that fails stops the whole paper', () async {
      measurements.failure = const NetworkFailure();

      expect((await collect()).tryGetError(), isA<RecordExportFailure>());
      expect(
        (await export.plans('circle-1')).tryGetError(),
        const NetworkFailure(),
      );
    });
  });
}

CareAppointment _visit(String id, int day, AppointmentStatus status) =>
    CareAppointment(
      id: id,
      kind: AppointmentKind.followUp,
      otherKind: null,
      scheduledOn: DateTime(2026, 10, day),
      time: '10:00',
      place: 'مستشفى',
      remoteMethod: null,
      companions: const [],
      status: status,
      updatedAt: DateTime.utc(2026, 10),
    );

MeasurementReading _reading(String id, DateTime at) => MeasurementReading(
  id: id,
  kind: MeasurementKind.glucose,
  outcome: MeasurementOutcome.read,
  recordedAt: at,
  measuredAt: at,
  valueOne: 100,
);

class _Medications extends Fake implements MedicationsRepository {
  final List<(DateTime, DateTime)> asked = <(DateTime, DateTime)>[];

  @override
  Future<Result<List<MedicationPlan>, Failure>> getPlans(
    String circleId,
  ) async => const Success(<MedicationPlan>[]);

  @override
  Future<Result<List<DoseOccurrence>, Failure>> getOccurrences(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) async {
    asked.add((from, to));
    return const Success(<DoseOccurrence>[]);
  }

  @override
  Future<Result<List<ExtraDose>, Failure>> getExtraDoses(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) async => const Success(<ExtraDose>[]);
}

class _Measurements extends Fake implements MeasurementsRepository {
  Failure? failure;

  @override
  Future<Result<List<MeasurementPlan>, Failure>> plans(String circleId) async =>
      failure == null ? const Success(<MeasurementPlan>[]) : Error(failure!);

  @override
  Future<Result<List<MeasurementReading>, Failure>> allReadings(
    String circleId,
  ) async => failure == null
      ? Success(<MeasurementReading>[
          // Already the first of October where the patient lives
          _reading('inside', DateTime.utc(2026, 9, 30, 22)),
          _reading('before', DateTime.utc(2026, 9, 30, 20)),
        ])
      : Error(failure!);

  @override
  Future<Result<List<MeasurementOccurrence>, Failure>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  ) async => const Success(<MeasurementOccurrence>[]);
}

class _Appointments extends Fake implements AppointmentsRepository {
  @override
  Future<Result<List<CareAppointment>, Failure>> appointments(
    String circleId,
  ) async => Success(<CareAppointment>[
    _visit('attended', 5, AppointmentStatus.completed),
    _visit('waiting', 6, AppointmentStatus.scheduled),
    _visit('later', 40, AppointmentStatus.completed),
  ]);
}

class _Visits extends Fake implements VisitsRepository {
  final List<String> asked = <String>[];

  @override
  Future<Result<VisitPaper?, Failure>> get(String circleId, String id) async {
    asked.add(id);
    return const Success(
      VisitPaper(
        summary: 'ملخص',
        recommendations: null,
        followUp: null,
        hasAudio: false,
      ),
    );
  }
}

class _Exporter extends Fake implements RecordExporter {}
