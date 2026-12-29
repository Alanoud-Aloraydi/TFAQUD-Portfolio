import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:equatable/equatable.dart';

class MyCircles extends Equatable {
  MyCircles({
    required this.accountId,
    required this.displayName,
    required this.profileComplete,
    this.avatarCode,
    this.latitude,
    this.longitude,
    required List<CareCircleSummary> circles,
  }) : circles = List.unmodifiable(circles);

  final String accountId;
  final String? displayName;
  final bool profileComplete;
  final String? avatarCode;

  final double? latitude;
  final double? longitude;
  final List<CareCircleSummary> circles;

  @override
  List<Object?> get props => [
    accountId,
    displayName,
    profileComplete,
    avatarCode,
    latitude,
    longitude,
    circles,
  ];
}

class CareCircleSummary extends Equatable {
  const CareCircleSummary({
    required this.id,
    required this.name,
    this.canManageMedications = false,
    bool? canManageMeasurements,
    bool? canManageAppointments,
    this.patientAvatarCode,
    this.isPatient = true,
    this.standsInForPatient = false,
    this.patientName,
    this.timeZone = defaultPatientZone,
  }) : canManageMeasurements = canManageMeasurements ?? canManageMedications,
       canManageAppointments = canManageAppointments ?? canManageMedications;

  final String id;
  final String name;

  final bool canManageMedications;

  final bool canManageMeasurements;

  final bool canManageAppointments;

  bool get canRecord =>
      canManageMedications || canManageMeasurements || canManageAppointments;
  final String? patientAvatarCode;

  final bool isPatient;

  final bool standsInForPatient;

  final String? patientName;

  final String timeZone;

  PatientClock get clock => PatientClock(timeZone);

  @override
  List<Object?> get props => [
    id,
    name,
    canManageMedications,
    canManageMeasurements,
    canManageAppointments,
    patientAvatarCode,
    isPatient,
    standsInForPatient,
    patientName,
    timeZone,
  ];
}
