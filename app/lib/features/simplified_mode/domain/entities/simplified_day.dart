import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/circles/domain/entities/circle_member.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:equatable/equatable.dart';

class SimplifiedDay extends Equatable {
  SimplifiedDay({
    required this.circleId,
    required this.circleName,
    required this.accountId,
    required this.isPatient,
    required this.displayName,
    required this.timeZone,
    required List<DoseOccurrence> doses,
    required List<MeasurementOccurrence> measurements,
    required List<CareAppointment> appointments,
    required List<CircleMember> family,
    required Map<String, String> reasons,
    this.avatarCode,
    this.prayers,
    this.latitude,
    this.longitude,
  }) : doses = List<DoseOccurrence>.unmodifiable(doses),
       measurements = List<MeasurementOccurrence>.unmodifiable(measurements),
       appointments = List<CareAppointment>.unmodifiable(appointments),
       family = List<CircleMember>.unmodifiable(family),
       reasons = Map<String, String>.unmodifiable(reasons);

  final String circleId;

  final String circleName;

  final String accountId;
  final bool isPatient;
  final String? displayName;
  final String? avatarCode;

  final String timeZone;

  PatientClock get clock => PatientClock(timeZone);

  CareCircleSummary get circle => CareCircleSummary(
    id: circleId,
    name: circleName,
    isPatient: isPatient,
    timeZone: timeZone,
  );

  final List<DoseOccurrence> doses;

  final List<MeasurementOccurrence> measurements;

  final List<CareAppointment> appointments;

  final List<CircleMember> family;

  final Map<String, String> reasons;

  final PrayerDay? prayers;

  final double? latitude;
  final double? longitude;

  @override
  List<Object?> get props => simplifiedDayProps(this);
}

List<Object?> simplifiedDayProps(SimplifiedDay day) => <Object?>[
  day.circleId,
  day.circleName,
  day.accountId,
  day.isPatient,
  day.displayName,
  day.avatarCode,
  day.timeZone,
  day.doses,
  day.measurements,
  day.appointments,
  day.family,
  day.reasons,
  day.prayers,
  day.latitude,
  day.longitude,
];
