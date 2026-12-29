import 'package:equatable/equatable.dart';

class AccountSummary extends Equatable {
  const AccountSummary({
    required this.firstName,
    required this.lastName,
    this.displayName = '',
    this.email,
    this.username,
    this.phoneNumber = '',
    this.patientCircleId,
    this.birthDate,
    this.city,
    this.avatarCode,
  });

  final String firstName;
  final String lastName;

  final String displayName;

  /// Null for an account from before emails
  final String? email;

  final String? username;

  final String phoneNumber;

  final String? patientCircleId;

  final DateTime? birthDate;
  final String? city;
  final String? avatarCode;

  bool get hasBasics => birthDate != null && city != null;

  /// What the person signs in with
  String get login => email ?? username ?? phoneNumber;

  String get fullName => '$firstName $lastName'.trim();

  bool get hasOwnCircle => patientCircleId != null;

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    displayName,
    email,
    username,
    phoneNumber,
    patientCircleId,
    birthDate,
    city,
    avatarCode,
  ];
}

enum PatientChoice { delete, keep }

class AccountDeletion extends Equatable {
  const AccountDeletion({
    this.patientChoice,
    this.deleteLastManagedCircles = false,
  });

  final PatientChoice? patientChoice;

  final bool deleteLastManagedCircles;

  AccountDeletion copyWith({
    PatientChoice? patientChoice,
    bool? deleteLastManagedCircles,
  }) => AccountDeletion(
    patientChoice: patientChoice ?? this.patientChoice,
    deleteLastManagedCircles:
        deleteLastManagedCircles ?? this.deleteLastManagedCircles,
  );

  @override
  List<Object?> get props => [patientChoice, deleteLastManagedCircles];
}
