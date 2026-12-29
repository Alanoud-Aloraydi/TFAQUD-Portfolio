import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/core/utils/watched.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/simplified_mode/domain/usecases/load_simplified_day.dart';

class SimplifiedModeUseCase {
  SimplifiedModeUseCase(
    this._loadDay,
    this._medications,
    this._measurements,
    this._appointments,
    this._snoozer,
  );

  final LoadSimplifiedDay _loadDay;
  final MedicationsUseCase _medications;
  final MeasurementsUseCase _measurements;
  final AppointmentsUseCase _appointments;
  final TaskSnoozer _snoozer;

  Future<Result<SimplifiedDay, Failure>> loadDay(DateTime now) => _loadDay(now);

  Watched<Map<String, TaskSnooze>> get snoozes => _snoozer.snoozes;

  Future<void> snooze(String circleId, TodayTask task, Duration after) async {
    final SnoozableTask? snoozable = task.snoozable(circleId);
    if (snoozable != null) await _snoozer.snooze(snoozable, after);
  }

  Future<Result<CareAppointment, Failure>> attendAppointment(
    String circleId,
    CareAppointment visit,
  ) => _appointments.setStatus(circleId, visit, AppointmentStatus.completed);

  Future<Result<DoseRecord, Failure>> takeDose(
    String circleId,
    DoseOccurrence dose,
    DateTime takenAt,
  ) => _medications.recordDose(
    circleId,
    dose,
    DoseRecordDraft(outcome: DoseOutcome.taken, takenAt: takenAt),
  );

  Future<Result<DoseRecord, Failure>> skipDose(
    String circleId,
    DoseOccurrence dose,
    DoseSkipReason? reason, {
    String? note,
  }) => _medications.recordDose(
    circleId,
    dose,
    DoseRecordDraft(
      outcome: DoseOutcome.skipped,
      skipReason: reason,
      skipReasonNote: note,
    ),
  );

  // The latest first and only those that hold a value
  Future<Result<List<MeasurementReading>, Failure>> recentReadings(
    String circleId,
    DateTime now, {
    int days = 7,
  }) async {
    final all = await _measurements.readings(
      circleId,
      addDays(now, -days),
      now,
    );
    DateTime takenAt(MeasurementReading reading) =>
        reading.measuredAt ?? reading.recordedAt;
    return all.mapSuccess(
      (List<MeasurementReading> readings) => <MeasurementReading>[
        for (final MeasurementReading reading in readings)
          if (reading.valueOne != null) reading,
      ]..sort((a, b) => takenAt(b).compareTo(takenAt(a))),
    );
  }

  Future<Result<MeasurementReading, Failure>> recordMeasurement(
    String circleId,
    MeasurementReadingDraft draft, {
    MeasurementOccurrence? occurrence,
  }) => _measurements.record(circleId, draft, occurrence: occurrence);
}
