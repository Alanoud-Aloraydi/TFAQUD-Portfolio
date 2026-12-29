import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_profile_draft.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/circles/domain/entities/medical_profile_draft.dart';

class MedicalFile extends Equatable {
  MedicalFile({
    required this.patient,
    required this.profile,
    required List<EmergencyContact> contacts,
  }) : contacts = List.unmodifiable(contacts);

  static const int maxContacts = 5;

  final PatientBasics patient;
  final MedicalProfileDraft profile;
  final List<EmergencyContact> contacts;

  bool get canAddContact => contacts.length < maxContacts;

  List<MedicalGap> get gaps => <MedicalGap>[
    if (profile.bloodType == null) MedicalGap.bloodType,
    if (profile.conditions == null) MedicalGap.conditions,
    if (profile.allergies == null) MedicalGap.allergies,
  ];

  bool get needsFilling => gaps.isNotEmpty;

  MedicalFile copyWith({
    PatientBasics? patient,
    MedicalProfileDraft? profile,
    List<EmergencyContact>? contacts,
  }) {
    return MedicalFile(
      patient: patient ?? this.patient,
      profile: profile ?? this.profile,
      contacts: contacts ?? this.contacts,
    );
  }

  @override
  List<Object?> get props => [patient, profile, contacts];
}

class PatientBasics extends Equatable {
  const PatientBasics({
    required this.firstName,
    required this.lastName,
    required this.birthDate,
    required this.city,
    required this.hasAccount,
    this.timeZone = defaultPatientZone,
  });

  final String firstName;
  final String lastName;
  final DateTime birthDate;
  final String city;

  final bool hasAccount;

  final String timeZone;

  String get fullName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    birthDate,
    city,
    hasAccount,
    timeZone,
  ];
}

class PatientUpdate extends Equatable {
  const PatientUpdate({
    required this.birthDate,
    required this.city,
    this.firstName,
    this.lastName,
    this.timeZone,
  });

  final DateTime birthDate;
  final String city;

  final String? firstName;
  final String? lastName;

  final String? timeZone;

  @override
  List<Object?> get props => [birthDate, city, firstName, lastName, timeZone];
}
