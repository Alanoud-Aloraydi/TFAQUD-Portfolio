import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:multiple_result/multiple_result.dart';

abstract interface class MedicalFileRepository {
  Future<Result<MedicalFile, Failure>> getMedicalFile(String circleId);

  Future<Result<MedicalProfileDraft, Failure>> updateMedicalProfile(
    String circleId,
    MedicalProfileDraft profile,
  );

  Future<Result<void, Failure>> updatePatient(
    String circleId,
    PatientUpdate update,
  );

  Future<Result<EmergencyContact, Failure>> addContact(
    String circleId,
    ContactDraft draft,
  );

  Future<Result<EmergencyContact, Failure>> updateContact(
    String circleId,
    String contactId,
    ContactDraft draft,
  );

  Future<Result<void, Failure>> deleteContact(
    String circleId,
    String contactId,
  );

  Future<Result<EmergencyCard, Failure>> getEmergencyCard(String circleId);
}
