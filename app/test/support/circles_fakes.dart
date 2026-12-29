import 'package:app/features/circles/domain/repositories/medical_file_repository.dart';
import 'package:app/features/circles/domain/repositories/circle_requests_repository.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/complete_circle_request.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_self_circle.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:app/features/circles/domain/repositories/circles_repository.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class CirclesFakeRepository extends Fake
    implements
        CirclesRepository,
        CircleRequestsRepository,
        MedicalFileRepository {
  static const AccountSummary reem = AccountSummary(
    firstName: 'Reem',
    lastName: 'Alahmadi',
    displayName: 'Reem',
    email: 'reem@example.com',
    username: 'reem_90',
    phoneNumber: '+966501234567',
  );
  static const CareCircleSummary newCircle = CareCircleSummary(
    id: 'new-circle',
    name: 'My care',
  );

  static const SentCircleRequest waitingRequest = SentCircleRequest(
    id: 'request-1',
    addressee: 'noura@example.com',
    proposedAppMode: CircleAppMode.simplified,
    status: CircleRequestStatus.pending,
  );

  static const ReceivedCircleRequest askedOfNoura = ReceivedCircleRequest(
    id: 'request-in-1',
    status: CircleRequestStatus.pending,
    circleName: 'أمي نورة',
    proposedAppMode: CircleAppMode.simplified,
    requesterName: 'سارة الحربي',
  );

  static const ReceivedCircleRequest agreedByNoura = ReceivedCircleRequest(
    id: 'request-in-1',
    status: CircleRequestStatus.accepted,
    circleName: 'أمي نورة',
    proposedAppMode: CircleAppMode.simplified,
    requesterName: 'سارة الحربي',
  );

  static const ReceivedInvitation invitedByKhaled = ReceivedInvitation(
    id: 'invitation-1',
    circleName: 'أمي نورة',
    invitedByName: 'خالد',
  );

  static const EmergencyContact khaled = EmergencyContact(
    id: 'contact-1',
    name: 'خالد',
    relation: 'son',
    phoneNumber: '+966512345678',
  );
  static const EmergencyContact huda = EmergencyContact(
    id: 'contact-2',
    name: 'هدى',
    relation: 'daughter',
    phoneNumber: '+966598765432',
  );

  static final MedicalFile nouraFile = MedicalFile(
    patient: PatientBasics(
      firstName: 'نورة',
      lastName: 'العتيبي',
      birthDate: DateTime(1954, 6, 5),
      city: 'بريدة',
      hasAccount: false,
    ),
    profile: const MedicalProfileDraft(
      bloodType: 'O+',
      conditions: ConditionsDraft.listed(codes: <String>['diabetes']),
      allergies: AllergiesDraft.none(),
    ),
    contacts: const <EmergencyContact>[khaled, huda],
  );

  static final MedicalFile nouraWithAccount = nouraFile.copyWith(
    patient: PatientBasics(
      firstName: 'نورة',
      lastName: 'العتيبي',
      birthDate: DateTime(1954, 6, 5),
      city: 'بريدة',
      hasAccount: true,
    ),
  );

  static final CircleOverview nouraOverview = CircleOverview(
    name: 'أمي نورة',
    patientName: 'نورة العتيبي',
    patientIsYou: false,
    patientUsesApp: false,
    patientBirthDate: DateTime(1954, 6, 5),
    city: 'بريدة',
    canManage: true,
    members: const <CircleMember>[CircleMember(name: 'Reem', isYou: true)],
    pendingInvitations: const <CirclePendingInvitation>[],
  );

  static final EmergencyCard nouraCard = EmergencyCard(
    firstName: 'نورة',
    lastName: 'العتيبي',
    profile: nouraFile.profile,
    contacts: const <EmergencyContact>[khaled, huda],
  );

  Result<AccountSummary, Failure> account = const Success(reem);
  Result<CareCircleSummary, Failure> created = const Success(newCircle);
  Result<CareCircleSummary, Failure> createdPatient = const Success(newCircle);
  Result<SentCircleRequest, Failure> sent = const Success(waitingRequest);

  Result<CircleInbox, Failure> inbox = const Success(CircleInbox.empty());
  Result<CircleRequestStatus, Failure> replied = const Success(
    CircleRequestStatus.accepted,
  );
  Result<String?, Failure> invitationReplied = const Success<String?, Failure>(
    'circle-from-invitation',
  );
  Result<(CareCircleSummary, CircleAppMode), Failure> completed = const Success(
    (newCircle, CircleAppMode.detailed),
  );
  Result<void, Failure> canceled = const Success(null);
  Result<void, Failure> deleted = const Success(null);

  Result<CircleOverview, Failure> circleOverview = Success(nouraOverview);
  Result<MedicalFile, Failure> medicalFile = Success(nouraFile);
  Result<EmergencyCard, Failure> emergencyCard = Success(nouraCard);
  Result<void, Failure> patientUpdated = const Success(null);
  Result<void, Failure> contactDeleted = const Success(null);

  Result<void, Failure> invited = const Success(null);
  Result<void, Failure> invitationChanged = const Success(null);
  Result<void, Failure> left = const Success(null);

  Future<Result<void, Failure>>? pendingMemberChange;

  final List<String> memberCalls = <String>[];

  Result<MedicalProfileDraft, Failure>? profileSaved;

  Result<EmergencyContact, Failure>? contactSaved;

  Future<Result<CareCircleSummary, Failure>>? pending;

  Future<Result<(CareCircleSummary, CircleAppMode), Failure>>? pendingCompleted;

  Future<Result<EmergencyContact, Failure>>? pendingContact;

  final List<Future<Result<MedicalFile, Failure>>> queuedFileReads =
      <Future<Result<MedicalFile, Failure>>>[];

  final List<NewSelfCircle> requests = <NewSelfCircle>[];
  final List<NewPatientCircle> patientCircles = <NewPatientCircle>[];
  final List<NewCircleRequest> sentRequests = <NewCircleRequest>[];
  int inboxReads = 0;

  final List<(String, bool)> requestAnswers = <(String, bool)>[];
  final List<(String, bool)> invitationAnswers = <(String, bool)>[];
  final List<String> completedIds = <String>[];
  final List<CompleteCircleRequest> completions = <CompleteCircleRequest>[];
  final List<String> canceledIds = <String>[];
  final List<AccountDeletion> deletions = <AccountDeletion>[];

  int medicalFileReads = 0;
  int emergencyCardReads = 0;
  int circleOverviewReads = 0;

  final List<String> saveCalls = <String>[];
  final List<PatientUpdate> patientUpdates = <PatientUpdate>[];
  final List<MedicalProfileDraft> profileUpdates = <MedicalProfileDraft>[];
  final List<ContactDraft> addedContacts = <ContactDraft>[];

  final List<(String, ContactDraft)> changedContacts =
      <(String, ContactDraft)>[];
  final List<String> deletedContactIds = <String>[];

  void reset() {
    account = const Success(reem);
    created = const Success(newCircle);
    createdPatient = const Success(newCircle);
    sent = const Success(waitingRequest);
    inbox = const Success(CircleInbox.empty());
    replied = const Success(CircleRequestStatus.accepted);
    invitationReplied = const Success<String?, Failure>(
      'circle-from-invitation',
    );
    completed = const Success((newCircle, CircleAppMode.detailed));
    canceled = const Success(null);
    deleted = const Success(null);
    circleOverview = Success(nouraOverview);
    medicalFile = Success(nouraFile);
    emergencyCard = Success(nouraCard);
    patientUpdated = const Success(null);
    contactDeleted = const Success(null);
    profileSaved = null;
    contactSaved = null;
    pending = null;
    pendingCompleted = null;
    pendingContact = null;
    queuedFileReads.clear();
    requests.clear();
    patientCircles.clear();
    sentRequests.clear();
    inboxReads = 0;
    requestAnswers.clear();
    invitationAnswers.clear();
    completedIds.clear();
    completions.clear();
    canceledIds.clear();
    deletions.clear();
    medicalFileReads = 0;
    emergencyCardReads = 0;
    circleOverviewReads = 0;
    saveCalls.clear();
    patientUpdates.clear();
    profileUpdates.clear();
    addedContacts.clear();
    changedContacts.clear();
    deletedContactIds.clear();
  }

  @override
  Future<Result<AccountSummary, Failure>> getAccount() async => account;

  @override
  Future<Result<CareCircleSummary, Failure>> createSelfCircle(
    NewSelfCircle circle,
  ) async {
    requests.add(circle);
    return pending ?? created;
  }

  @override
  Future<Result<CareCircleSummary, Failure>> createPatientCircle(
    NewPatientCircle circle,
  ) async {
    patientCircles.add(circle);
    return pending ?? createdPatient;
  }

  @override
  Future<Result<SentCircleRequest, Failure>> sendCircleRequest(
    NewCircleRequest request,
  ) async {
    sentRequests.add(request);
    return sent;
  }

  @override
  Future<Result<CircleInbox, Failure>> getInbox() async {
    inboxReads++;
    return inbox;
  }

  @override
  Future<Result<CircleRequestStatus, Failure>> respondToRequest(
    String id, {
    required bool accept,
  }) async {
    requestAnswers.add((id, accept));
    return replied;
  }

  @override
  Future<Result<String?, Failure>> respondToInvitation(
    String id, {
    required bool accept,
  }) async {
    invitationAnswers.add((id, accept));
    return invitationReplied;
  }

  @override
  Future<Result<(CareCircleSummary, CircleAppMode), Failure>> completeRequest(
    String id,
    CompleteCircleRequest request,
  ) async {
    completedIds.add(id);
    completions.add(request);
    return pendingCompleted ?? completed;
  }

  @override
  Future<Result<void, Failure>> cancelRequest(String id) async {
    canceledIds.add(id);
    return canceled;
  }

  @override
  Future<Result<void, Failure>> deleteAccount(AccountDeletion deletion) async {
    deletions.add(deletion);
    return deleted;
  }

  @override
  Future<Result<CircleOverview, Failure>> getCircleOverview(
    String circleId,
  ) async {
    circleOverviewReads++;
    return circleOverview;
  }

  @override
  Future<Result<void, Failure>> inviteManager(
    String circleId,
    String addressee,
  ) async {
    memberCalls.add('invite:$addressee');
    return await pendingMemberChange ?? invited;
  }

  @override
  Future<Result<void, Failure>> resendManagerInvitation(
    String circleId,
    String invitationId,
  ) async {
    memberCalls.add('resend:$invitationId');
    return await pendingMemberChange ?? invitationChanged;
  }

  @override
  Future<Result<void, Failure>> cancelManagerInvitation(
    String circleId,
    String invitationId,
  ) async {
    memberCalls.add('cancel:$invitationId');
    return await pendingMemberChange ?? invitationChanged;
  }

  @override
  Future<Result<void, Failure>> setMemberEditAccess(
    String circleId,
    String accountId, {
    required CareArea area,
    required bool allowed,
  }) async {
    memberCalls.add('access:$accountId:${area.name}:$allowed');
    return await pendingMemberChange ?? invitationChanged;
  }

  @override
  Future<Result<void, Failure>> handOverLeadership(
    String circleId,
    String accountId,
  ) async {
    memberCalls.add('leader:$accountId');
    return await pendingMemberChange ?? invitationChanged;
  }

  @override
  Future<Result<void, Failure>> removeMember(
    String circleId,
    String accountId,
  ) async {
    memberCalls.add('remove:$accountId');
    return await pendingMemberChange ?? invitationChanged;
  }

  @override
  Future<Result<void, Failure>> leaveCircle(
    String circleId, {
    required bool confirmDelete,
  }) async {
    memberCalls.add('leave:$confirmDelete');
    return await pendingMemberChange ?? left;
  }

  @override
  Future<Result<MedicalFile, Failure>> getMedicalFile(String circleId) {
    medicalFileReads++;
    if (queuedFileReads.isNotEmpty) return queuedFileReads.removeAt(0);
    return Future<Result<MedicalFile, Failure>>.value(medicalFile);
  }

  @override
  Future<Result<MedicalProfileDraft, Failure>> updateMedicalProfile(
    String circleId,
    MedicalProfileDraft profile,
  ) async {
    saveCalls.add('profile');
    profileUpdates.add(profile);
    return profileSaved ?? Success<MedicalProfileDraft, Failure>(profile);
  }

  @override
  Future<Result<void, Failure>> updatePatient(
    String circleId,
    PatientUpdate update,
  ) async {
    saveCalls.add('patient');
    patientUpdates.add(update);
    return patientUpdated;
  }

  @override
  Future<Result<EmergencyContact, Failure>> addContact(
    String circleId,
    ContactDraft draft,
  ) async {
    saveCalls.add('add');
    addedContacts.add(draft);
    return pendingContact ??
        contactSaved ??
        Success<EmergencyContact, Failure>(
          EmergencyContact(
            id: 'new-contact',
            name: draft.name,
            relation: draft.relation,
            phoneNumber: draft.phoneNumber,
          ),
        );
  }

  @override
  Future<Result<EmergencyContact, Failure>> updateContact(
    String circleId,
    String contactId,
    ContactDraft draft,
  ) async {
    saveCalls.add('change');
    changedContacts.add((contactId, draft));
    return pendingContact ??
        contactSaved ??
        Success<EmergencyContact, Failure>(
          EmergencyContact(
            id: contactId,
            name: draft.name,
            relation: draft.relation,
            phoneNumber: draft.phoneNumber,
          ),
        );
  }

  @override
  Future<Result<void, Failure>> deleteContact(
    String circleId,
    String contactId,
  ) async {
    saveCalls.add('delete');
    deletedContactIds.add(contactId);
    return contactDeleted;
  }

  @override
  Future<Result<EmergencyCard, Failure>> getEmergencyCard(
    String circleId,
  ) async {
    emergencyCardReads++;
    return emergencyCard;
  }
}
