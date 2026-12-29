import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_group.dart';
import 'package:app/features/appointments/domain/entities/appointment_outcome.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';

class AppointmentsUseCase {
  AppointmentsUseCase(this._repository);

  final AppointmentsRepository _repository;

  Stream<String> get changes => _repository.changes;

  Future<Result<List<CareAppointment>, Failure>> appointments(
    String circleId,
  ) => _repository.appointments(circleId);

  Future<Result<AppointmentCompanions, Failure>> companions(String circleId) =>
      _repository.companions(circleId);

  Future<Result<CareAppointment, Failure>> create(
    String circleId,
    AppointmentDraft draft,
  ) => _repository.create(circleId, draft);

  Future<Result<CareAppointment, Failure>> revise(
    String circleId,
    CareAppointment appointment,
    AppointmentDraft draft,
  ) => _repository.revise(circleId, appointment, draft);

  Future<Result<CareAppointment, Failure>> setStatus(
    String circleId,
    CareAppointment appointment,
    AppointmentStatus status,
  ) => _repository.setStatus(circleId, appointment, status);

  Future<Result<CareAppointment, Failure>> changeOutcome(
    String circleId,
    CareAppointment appointment,
    AppointmentOutcome outcome,
  ) => _repository.changeOutcome(circleId, appointment, outcome);
}
