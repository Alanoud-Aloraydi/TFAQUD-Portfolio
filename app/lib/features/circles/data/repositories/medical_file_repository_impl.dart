import 'package:app/features/circles/domain/repositories/medical_file_repository.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/circles/data/datasources/medical_file_remote_data_source.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_exceptions.dart';
import 'package:app/core/network/api_error_body.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:multiple_result/multiple_result.dart';

class MedicalFileRepositoryImpl
    with RepositoryGuard
    implements MedicalFileRepository {
  const MedicalFileRepositoryImpl(this._remote);

  final BaseMedicalFileRemoteDataSource _remote;

  @override
  Future<Result<MedicalFile, Failure>> getMedicalFile(String circleId) =>
      guard(() => _remote.getMedicalFile(circleId));

  @override
  Future<Result<MedicalProfileDraft, Failure>> updateMedicalProfile(
    String circleId,
    MedicalProfileDraft profile,
  ) => guard(
    () => _remote.updateMedicalProfile(circleId, profile),
    failure: _medicalFailure,
  );

  @override
  Future<Result<void, Failure>> updatePatient(
    String circleId,
    PatientUpdate update,
  ) => guard(
    () => _remote.updatePatient(circleId, update),
    failure: _medicalFailure,
  );

  @override
  Future<Result<EmergencyContact, Failure>> addContact(
    String circleId,
    ContactDraft draft,
  ) => guard(
    () => _remote.addContact(circleId, draft),
    failure: _medicalFailure,
  );

  @override
  Future<Result<EmergencyContact, Failure>> updateContact(
    String circleId,
    String contactId,
    ContactDraft draft,
  ) => guard(
    () => _remote.updateContact(circleId, contactId, draft),
    failure: _medicalFailure,
  );

  @override
  Future<Result<void, Failure>> deleteContact(
    String circleId,
    String contactId,
  ) => guard(() => _remote.deleteContact(circleId, contactId));

  @override
  Future<Result<EmergencyCard, Failure>> getEmergencyCard(String circleId) =>
      guard(() => _remote.getEmergencyCard(circleId));
}

Failure _medicalFailure(Object error) {
  return switch (apiErrorCodeOf(error)) {
    ApiErrorCodes.tooManyContacts => const TooManyContactsFailure(),
    ApiErrorCodes.duplicateContact => const DuplicateContactFailure(),
    ApiErrorCodes.profileIncomplete => const ProfileIncompleteFailure(),
    _ => FailureExceptions.getException(error),
  };
}
