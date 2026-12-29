import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/errors/result_steps.dart';
import 'package:app/features/home/domain/repositories/record_exporter.dart';
import 'package:app/features/home/domain/entities/record_pdf_model.dart';
import 'package:app/features/home/domain/entities/record_export_failure.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/visit_paper.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/domain/usecases/visits_use_case.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/home/domain/entities/export_period.dart';
import 'package:app/features/home/domain/entities/record_export_data.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';

// Gathers what the person chose from every record and shares it as one PDF
class ExportRecord {
  const ExportRecord(
    this._medications,
    this._measurements,
    this._appointments,
    this._visits,
    this._exporter,
  );

  // The server answers at most a month at a time
  static const int _chunkDays = 31;

  final MedicationsUseCase _medications;
  final MeasurementsUseCase _measurements;
  final AppointmentsUseCase _appointments;
  final VisitsUseCase _visits;
  final RecordExporter _exporter;

  Future<Result<RecordPlans, Failure>> plans(String circleId) => stepByStep(
    (Take take) async => (
      medications: take(await _medications.getPlans(circleId)),
      measurements: take(await _measurements.plans(circleId)),
    ),
  );

  Future<Result<void, Failure>> share({
    required RecordPdfDocument document,
    required String Function(int page, int pages) pageLabel,
    required String filename,
  }) => _exporter.share(
    document: document,
    pageLabel: pageLabel,
    filename: filename,
  );

  Future<Result<RecordExportData, Failure>> collect({
    required String circleId,
    required RecordExportOptions options,
    required ExportPeriod period,
    required PatientClock clock,
    required List<MedicationPlan> plans,
    required MedicalFile? medicalFile,
  }) async {
    final result = await stepByStep((Take take) async {
      Future<List<T>> chunks<T>(Chunk<T> read) =>
          _chunked(circleId, period, read, take);
      final appointments = options.appointments
          ? take(await _appointments.appointments(circleId))
                .where((item) => period.contains(item.scheduledOn))
                .toList()
          : const <CareAppointment>[];
      return RecordExportData(
        options: options,
        period: period,
        clock: clock,
        plans: plans,
        medicalFile: options.patient ? medicalFile : null,
        doses: options.medications
            ? await chunks(_medications.getOccurrences)
            : const [],
        extraDoses: options.medications
            ? await chunks(_medications.getExtraDoses)
            : const [],
        readings: options.measurements
            ? take(await _measurements.allReadings(circleId))
                  .where((item) => _within(period, _readingDay(item, clock)))
                  .toList()
            : const [],
        measurementTasks: options.measurements
            ? await chunks(_measurements.occurrences)
            : const [],
        appointments: appointments,
        visits: options.appointments
            ? await _visitPapersOf(circleId, appointments, take)
            : const <String, VisitPaper>{},
      );
    });
    return result.mapError((_) => const RecordExportFailure());
  }

  Future<List<T>> _chunked<T>(
    String circleId,
    ExportPeriod period,
    Chunk<T> read,
    Take take,
  ) async {
    final items = <T>[];
    var start = period.start;
    while (!start.isAfter(period.end)) {
      final candidate = DateTime(
        start.year,
        start.month,
        start.day + _chunkDays,
      );
      final end = candidate.isAfter(period.end) ? period.end : candidate;
      items.addAll(take(await read(circleId, start, end)));
      start = DateTime(end.year, end.month, end.day + 1);
    }
    return items;
  }

  bool _within(ExportPeriod period, DateTime? day) =>
      day != null && period.contains(day);

  DateTime? _readingDay(MeasurementReading reading, PatientClock clock) {
    final DateTime? at = reading.measuredAt;
    return at == null ? reading.scheduledOn : clock.wallTime(at);
  }

  Future<Map<String, VisitPaper>> _visitPapersOf(
    String circleId,
    List<CareAppointment> appointments,
    Take take,
  ) async {
    final completed = appointments.where(
      (item) => item.status == AppointmentStatus.completed,
    );
    final entries = await Future.wait(
      completed.map(
        (item) async =>
            MapEntry(item.id, take(await _visits.get(circleId, item.id))),
      ),
    );
    return {
      for (final entry in entries)
        if (entry.value != null) entry.key: entry.value!,
    };
  }
}

typedef Chunk<T> = Future<Result<List<T>, Failure>> Function(
  String circleId,
  DateTime from,
  DateTime to,
);

typedef RecordPlans = ({
  List<MedicationPlan> medications,
  List<MeasurementPlan> measurements,
});
