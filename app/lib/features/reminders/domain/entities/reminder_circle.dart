import 'package:app/core/utils/appointment_audience.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:equatable/equatable.dart';

class ReminderCircle extends Equatable {
  const ReminderCircle({
    required this.id,
    required this.name,
    required this.viewerId,
    required this.viewerIsPatient,
    this.viewerStandsIn = false,
    required this.timeZone,
  });

  final String id;
  final String name;

  final String? viewerId;

  final bool viewerIsPatient;

  final bool viewerStandsIn;

  final String timeZone;

  PatientClock get clock => PatientClock(timeZone);

  bool remindsOfAppointment(Iterable<String> companionIds) => goesToAppointment(
    isPatient: viewerIsPatient,
    viewerId: viewerId,
    companionIds: companionIds,
    standsIn: viewerStandsIn,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    viewerId,
    viewerIsPatient,
    viewerStandsIn,
    timeZone,
  ];
}
