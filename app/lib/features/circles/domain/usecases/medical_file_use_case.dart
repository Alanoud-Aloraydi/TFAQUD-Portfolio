import 'package:app/features/circles/domain/repositories/medical_file_repository.dart';

import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:multiple_result/multiple_result.dart';

class MedicalFileUseCase {
  MedicalFileUseCase(this._repository);

  final MedicalFileRepository _repository;

  Future<Result<MedicalFile, Failure>> getMedicalFile(String circleId) =>
      _repository.getMedicalFile(circleId);

  final StreamController<(String, MedicalFile)> _savedFiles =
      StreamController<(String, MedicalFile)>.broadcast();

  Stream<MedicalFile> medicalFileSaves(String circleId) => _savedFiles.stream
      .where(((String, MedicalFile) saved) => saved.$1 == circleId)
      .map(((String, MedicalFile) saved) => saved.$2);

  void medicalFileSaved(String circleId, MedicalFile file) =>
      _savedFiles.add((circleId, file));

  Future<Result<MedicalProfileDraft, Failure>> updateMedicalProfile(
    String circleId,
    MedicalProfileDraft profile,
  ) => _repository.updateMedicalProfile(circleId, profile);

  Future<Result<void, Failure>> updatePatient(
    String circleId,
    PatientUpdate update,
  ) => _repository.updatePatient(circleId, update);

  Future<Result<EmergencyContact, Failure>> addContact(
    String circleId,
    ContactDraft draft,
  ) => _repository.addContact(circleId, draft);

  Future<Result<EmergencyContact, Failure>> updateContact(
    String circleId,
    String contactId,
    ContactDraft draft,
  ) => _repository.updateContact(circleId, contactId, draft);

  Future<Result<void, Failure>> deleteContact(
    String circleId,
    String contactId,
  ) => _repository.deleteContact(circleId, contactId);

  Future<Result<EmergencyCard, Failure>> getEmergencyCard(String circleId) =>
      _repository.getEmergencyCard(circleId);
}
