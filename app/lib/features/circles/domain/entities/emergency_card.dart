import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_profile_draft.dart';
import 'package:equatable/equatable.dart';

class EmergencyCard extends Equatable {
  EmergencyCard({
    required this.firstName,
    required this.lastName,
    required this.profile,
    required List<EmergencyContact> contacts,
  }) : contacts = List.unmodifiable(contacts);

  final String firstName;
  final String lastName;

  final MedicalProfileDraft profile;
  final List<EmergencyContact> contacts;

  String get fullName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [firstName, lastName, profile, contacts];
}
