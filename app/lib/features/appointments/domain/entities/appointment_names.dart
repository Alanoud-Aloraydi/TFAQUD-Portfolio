import 'package:app/features/appointments/domain/entities/appointment.dart';

String? appointmentClinic(CareAppointment value) {
  final String? clinic = value.specialty?.trim();
  return clinic == null || clinic.isEmpty ? null : clinic;
}

String visitName(CareAppointment visit, String Function(String key) words) {
  final String kind = visit.kind == AppointmentKind.other
      ? visit.otherKind ?? words('appointments.kinds.other')
      : words('appointments.kinds.${visit.kind.name}');
  final String? clinic = appointmentClinic(visit);
  return clinic == null ? kind : '$kind، $clinic';
}
