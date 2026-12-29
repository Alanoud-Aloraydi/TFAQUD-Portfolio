import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/entities/medical_options.dart';
import 'package:multiple_result/multiple_result.dart';

class EmergencyContacts {
  const EmergencyContacts(this._medicalFiles);

  final MedicalFileUseCase _medicalFiles;

  Future<Result<EmergencyContact, Failure>> save(
    String circleId, {
    required String? contactId,
    required String name,
    required String relation,
    required String relationOther,
    required String nationalNumber,
  }) {
    final ContactDraft draft = ContactDraft(
      name: name.trim(),
      relation: relation,
      relationOther: relation == MedicalOptions.other
          ? relationOther.trim()
          : null,
      phoneNumber: SaudiMobile.international(nationalNumber),
    );
    return contactId == null
        ? _medicalFiles.addContact(circleId, draft)
        : _medicalFiles.updateContact(circleId, contactId, draft);
  }

  // Another manager removing it first leaves it gone either way
  Future<Result<void, Failure>> delete(
    String circleId,
    String contactId,
  ) async {
    final result = await _medicalFiles.deleteContact(circleId, contactId);
    return result.tryGetError() is NotFoundFailure
        ? const Success(null)
        : result;
  }

  MedicalFile kept(
    String circleId,
    MedicalFile current,
    EmergencyContact saved, {
    required bool isNew,
  }) => _publish(
    circleId,
    current.copyWith(
      contacts: isNew
          ? <EmergencyContact>[...current.contacts, saved]
          : <EmergencyContact>[
              for (final EmergencyContact contact in current.contacts)
                contact.id == saved.id ? saved : contact,
            ],
    ),
  );

  MedicalFile removed(String circleId, MedicalFile current, String contactId) =>
      _publish(
        circleId,
        current.copyWith(
          contacts: <EmergencyContact>[
            for (final EmergencyContact contact in current.contacts)
              if (contact.id != contactId) contact,
          ],
        ),
      );

  MedicalFile _publish(String circleId, MedicalFile file) {
    _medicalFiles.medicalFileSaved(circleId, file);
    return file;
  }

  // Members who can be picked as a contact: not the patient and a valid mobile
  List<CircleMember> candidates(CircleOverview overview) => <CircleMember>[
    for (final CircleMember member in overview.members)
      if (!member.isPatient &&
          member.phoneNumber != null &&
          SaudiMobile.isValid(SaudiMobile.national(member.phoneNumber!)))
        member,
  ];
}
