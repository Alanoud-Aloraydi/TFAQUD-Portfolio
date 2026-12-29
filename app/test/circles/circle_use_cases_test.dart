import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/repositories/circles_repository.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/emergency_contacts.dart';
import 'package:app/features/circles/domain/usecases/manage_circle_members.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/circles_fakes.dart';

void main() {
  group('EmergencyContacts', () {
    late CirclesFakeRepository circles;
    late EmergencyContacts contacts;
    final MedicalFile file = CirclesFakeRepository.nouraFile;

    setUp(() {
      circles = CirclesFakeRepository();
      contacts = EmergencyContacts(MedicalFileUseCase(circles));
    });

    Future<Result<EmergencyContact, Failure>> save({
      String? contactId,
      String relation = 'son',
    }) => contacts.save(
      'circle-1',
      contactId: contactId,
      name: ' خالد ',
      relation: relation,
      relationOther: ' جار ',
      nationalNumber: '512345678',
    );

    test('a contact is sent clean with an international number', () async {
      await save();

      expect(circles.addedContacts, const <ContactDraft>[
        ContactDraft(
          name: 'خالد',
          relation: 'son',
          phoneNumber: '+966512345678',
        ),
      ]);
    });

    test('the typed relation goes only with another relation', () async {
      await save(relation: 'other');

      expect(circles.addedContacts.single.relationOther, 'جار');
    });

    test('a contact that exists is updated', () async {
      await save(contactId: 'contact-1');

      expect(circles.addedContacts, isEmpty);
      expect(circles.changedContacts.single.$1, 'contact-1');
    });

    test('a contact somebody removed first counts as removed', () async {
      circles.contactDeleted = const Error(NotFoundFailure());
      expect(
        (await contacts.delete('circle-1', 'contact-1')).isSuccess(),
        isTrue,
      );

      circles.contactDeleted = const Error(NetworkFailure());
      expect(
        (await contacts.delete('circle-1', 'contact-1')).tryGetError(),
        const NetworkFailure(),
      );
    });

    test('the file keeps the saved contact in its place', () {
      const EmergencyContact renamed = EmergencyContact(
        id: 'contact-1',
        name: 'خالد الأكبر',
        relation: 'son',
        phoneNumber: '+966512345678',
      );

      final MedicalFile kept = contacts.kept(
        'circle-1',
        file,
        renamed,
        isNew: false,
      );

      expect(kept.contacts, <EmergencyContact>[
        renamed,
        CirclesFakeRepository.huda,
      ]);
      expect(
        contacts.removed('circle-1', file, 'contact-1').contacts,
        <EmergencyContact>[CirclesFakeRepository.huda],
      );
    });

    test('the patient and numbers that cannot be called are not offered', () {
      CircleMember member(
        String name, {
        String? phone,
        bool isPatient = false,
      }) => CircleMember(
        name: name,
        isYou: false,
        isPatient: isPatient,
        phoneNumber: phone,
      );
      final CircleOverview circle = CircleOverview(
        name: 'دائرة',
        patientName: 'نورة',
        patientIsYou: false,
        patientUsesApp: true,
        patientBirthDate: DateTime(1954, 6, 5),
        city: 'الرياض',
        canManage: true,
        members: <CircleMember>[
          member('نورة', phone: '+966512345678', isPatient: true),
          member('سارة', phone: '+966598765432'),
          member('هدى'),
          member('علي', phone: '+97150123456'),
        ],
        pendingInvitations: const [],
      );

      expect(
        contacts.candidates(circle).map((CircleMember item) => item.name),
        <String>['سارة'],
      );
    });
  });

  group('ManageCircleMembers', () {
    late _Invitations repository;
    late ManageCircleMembers members;

    setUp(() {
      repository = _Invitations();
      members = ManageCircleMembers(CirclesUseCase(repository));
    });

    test('a login that is not valid never reaches the server', () async {
      final result = await members.invite('circle-1', 'خالد');

      expect(result.tryGetError()?.messageKey, 'auth.login_invalid');
      expect(repository.invited, isEmpty);
    });

    test('an email is invited as the server keeps it', () async {
      await members.invite('circle-1', ' Sami@Example.com ');

      expect(repository.invited, <String>['sami@example.com']);
    });

    test('a circle that changed elsewhere is read again', () {
      expect(members.outdatedBy(const ForbiddenFailure()), isTrue);
      expect(members.outdatedBy(const NotFoundFailure()), isTrue);
      expect(members.outdatedBy(const InvitationUnavailableFailure()), isTrue);
      expect(members.outdatedBy(const NetworkFailure()), isFalse);
      expect(members.outdatedBy(null), isFalse);
    });
  });
}

class _Invitations extends Fake implements CirclesRepository {
  final List<String> invited = <String>[];

  @override
  Future<Result<void, Failure>> inviteManager(
    String circleId,
    String addressee,
  ) async {
    invited.add(addressee);
    return const Success(null);
  }
}
