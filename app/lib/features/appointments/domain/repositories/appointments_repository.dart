import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_group.dart';
import 'package:app/features/appointments/domain/entities/appointment_outcome.dart';

abstract class AppointmentsRepository {
  Stream<String> get changes;

  Future<Result<List<CareAppointment>, Failure>> appointments(String circleId);

  Future<Result<AppointmentCompanions, Failure>> companions(String circleId);

  Future<Result<CareAppointment, Failure>> create(
    String circleId,
    AppointmentDraft draft,
  );

  Future<Result<CareAppointment, Failure>> revise(
    String circleId,
    CareAppointment appointment,
    AppointmentDraft draft,
  );

  Future<Result<CareAppointment, Failure>> setStatus(
    String circleId,
    CareAppointment appointment,
    AppointmentStatus status,
  );

  Future<Result<CareAppointment, Failure>> changeOutcome(
    String circleId,
    CareAppointment appointment,
    AppointmentOutcome outcome,
  );
}
