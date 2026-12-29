import 'package:app/core/errors/login_failures.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/auth_fakes.dart';
import '../support/circles_fakes.dart';
import '../support/home_fakes.dart';

SentCircleRequest _sent(String id, CircleRequestStatus status) =>
    SentCircleRequest(
      id: id,
      addressee: 'noura@example.com',
      proposedAppMode: CircleAppMode.simplified,
      status: status,
    );

void main() {
  late CirclesFakeRepository circles;
  late OfflineAuthRepository auth;
  late OfflineProfileRepository onboarding;
  late MyCirclesUseCase home;
  late AccountCubit cubit;

  setUp(() {
    circles = CirclesFakeRepository();
    auth = OfflineAuthRepository();
    onboarding = OfflineProfileRepository();
    home = MyCirclesUseCase(HomeFakeRepository());
    final CirclesUseCase useCase = CirclesUseCase(circles);
    final CircleRequestsUseCase requests = CircleRequestsUseCase(circles);
    cubit = AccountCubit(
      requests,
      loadAccount: LoadAccount(useCase, requests, home),
      saveProfile: SaveAccountProfile(ProfileUseCase(onboarding), home),
      deleteAccount: DeleteAccount(useCase, AuthUseCase(auth)),
    );
  });

  tearDown(() => cubit.close());

  group('load', () {
    test(
      'shows the account and the requests that wait for the patient',
      () async {
        circles.inbox = Success(
          CircleInbox(
            sent: <SentCircleRequest>[
              _sent('a', CircleRequestStatus.pending),
              _sent('b', CircleRequestStatus.accepted),
              _sent('c', CircleRequestStatus.declined),
            ],
            received: const [],
            invitations: const [],
          ),
        );
        await cubit.load();
        expect(cubit.state.status, AccountStatus.ready);
        expect(cubit.state.account, CirclesFakeRepository.reem);
        expect(cubit.state.sent.map((SentCircleRequest r) => r.id), <String>[
          'a',
          'b',
        ]);
      },
    );

    test('still shows the account when only the requests fail', () async {
      circles.inbox = const Error(NetworkFailure());
      await cubit.load();
      expect(cubit.state.status, AccountStatus.ready);
      expect(cubit.state.sent, isEmpty);
    });

    test('a failure to read the account can be retried', () async {
      circles.account = const Error(NetworkFailure());
      await cubit.load();
      expect(cubit.state.status, AccountStatus.failure);
      expect(cubit.state.messageKey, 'error.network');
      circles.account = const Success(CirclesFakeRepository.reem);
      await cubit.load();
      expect(cubit.state.status, AccountStatus.ready);
    });

    test('an ended sign-in is reported', () async {
      circles.account = const Error(SessionExpiredFailure());
      await cubit.load();
      expect(cubit.state.sessionEnded, isTrue);
    });

    test('a refresh that fails keeps the page and says why once', () async {
      await cubit.load();
      circles.account = const Error(NetworkFailure());
      await cubit.load();
      expect(cubit.state.status, AccountStatus.ready);
      expect(cubit.state.account, CirclesFakeRepository.reem);
      expect(cubit.state.errorKey, 'error.network');
      cubit.messagesShown();
      expect(cubit.state.errorKey, isNull);
    });

    test('a reload during the delete questions keeps them', () async {
      await cubit.load();
      cubit.startDelete();
      await cubit.load();
      expect(cubit.state.deletePrompt, DeletePrompt.confirm);
    });

    test('a retry after a failed first read clears the old message', () async {
      circles.account = const Error(NetworkFailure());
      await cubit.load();
      circles.account = const Success(CirclesFakeRepository.reem);
      await cubit.load();
      expect(cubit.state.messageKey, isNull);
    });
  });

  group('changing the names', () {
    setUp(() => cubit.load());

    test('sends all three names, trimmed, and shows them at once', () async {
      final Future<String?> signal = home.changes.first;
      final String? failure = await cubit.saveProfile(
        const ProfileChanges(
          firstName: ' Reem ',
          lastName: ' Alahmadi',
          displayName: ' Ree ',
        ),
      );
      expect(failure, isNull);
      expect(
        onboarding.saved.single,
        const ProfileChanges(
          firstName: 'Reem',
          lastName: 'Alahmadi',
          displayName: 'Ree',
        ),
      );
      expect(cubit.state.account?.displayName, 'Ree');
      expect(cubit.state.account?.phoneNumber, '+966501234567');
      expect(
        cubit.state.account?.avatarCode,
        CirclesFakeRepository.reem.avatarCode,
      );
      expect(cubit.state.noticeKey, 'account.saved');
      expect(await signal, isNull);
    });

    test('an empty name sends nothing', () async {
      expect(
        await cubit.saveProfile(
          const ProfileChanges(
            firstName: 'Reem',
            lastName: '  ',
            displayName: 'Reem',
          ),
        ),
        'common.field_required',
      );
      expect(onboarding.saved, isEmpty);
    });

    test('a refusal gives the message back and keeps the old names', () async {
      onboarding.result = const Error(NetworkFailure());
      expect(
        await cubit.saveProfile(
          const ProfileChanges(
            firstName: 'Reem',
            lastName: 'Alahmadi',
            displayName: 'Ree',
          ),
        ),
        'error.network',
      );
      expect(cubit.state.account?.displayName, 'Reem');
      expect(cubit.state.noticeKey, isNull);
    });

    test('the notice can be cleared once it was shown', () async {
      await cubit.saveProfile(
        const ProfileChanges(
          firstName: 'Reem',
          lastName: 'Alahmadi',
          displayName: 'Ree',
        ),
      );
      cubit.messagesShown();
      expect(cubit.state.noticeKey, isNull);
    });

    test('a new city is sent and shown; the same city again is not', () async {
      Future<void> save() => cubit.saveProfile(
        const ProfileChanges(
          firstName: 'Reem',
          lastName: 'Alahmadi',
          displayName: 'Reem',
          city: 'جدة',
        ),
      );

      await save();
      expect(onboarding.saved.last.city, 'جدة');
      expect(cubit.state.account?.city, 'جدة');

      await save();
      expect(onboarding.saved.last.city, isNull);
      expect(cubit.state.account?.city, 'جدة');
    });
  });

  group('changing the username and the phone', () {
    setUp(() => cubit.load());

    Future<String?> save({String? username, String? phone}) =>
        cubit.saveProfile(
          ProfileChanges(
            firstName: 'Reem',
            lastName: 'Alahmadi',
            displayName: 'Reem',
            username: username,
            phoneNumber: phone,
          ),
        );

    test('only what changed is sent', () async {
      expect(await save(username: 'reem_90', phone: '+966509999999'), isNull);

      expect(onboarding.saved.single.username, isNull);
      expect(onboarding.saved.single.phoneNumber, '+966509999999');
      expect(cubit.state.account?.username, 'reem_90');
      expect(cubit.state.account?.phoneNumber, '+966509999999');
    });

    test('the number can be removed', () async {
      expect(await save(phone: ''), isNull);

      expect(onboarding.saved.single.phoneNumber, '');
      expect(cubit.state.account?.phoneNumber, '');
    });

    test('a username or a number that is not valid sends nothing', () async {
      expect(await save(username: 'ريم'), 'account.username_invalid');
      expect(await save(username: ''), 'account.username_invalid');
      expect(await save(phone: '+96612'), 'auth.phone_hint');
      expect(onboarding.saved, isEmpty);
    });

    test('a username someone has keeps the old one', () async {
      onboarding.result = const Error(UsernameTakenFailure());

      expect(await save(username: 'lina'), 'account.username_taken');
      expect(cubit.state.account?.username, 'reem_90');
    });
  });

  group('canceling a request', () {
    test('takes it off the list', () async {
      circles.inbox = Success(
        CircleInbox(
          sent: <SentCircleRequest>[
            _sent('a', CircleRequestStatus.pending),
            _sent('b', CircleRequestStatus.pending),
          ],
          received: const [],
          invitations: const [],
        ),
      );
      await cubit.load();
      expect(await cubit.cancelRequest('a'), isTrue);
      expect(circles.canceledIds, <String>['a']);
      expect(cubit.state.sent.map((SentCircleRequest r) => r.id), <String>[
        'b',
      ]);
      expect(cubit.state.noticeKey, 'account.request_canceled');
    });

    test('a refusal keeps the list and says why', () async {
      circles.inbox = Success(
        CircleInbox(
          sent: <SentCircleRequest>[_sent('a', CircleRequestStatus.pending)],
          received: const [],
          invitations: const [],
        ),
      );
      await cubit.load();
      circles.canceled = const Error(NetworkFailure());
      expect(await cubit.cancelRequest('a'), isFalse);
      expect(cubit.state.sent, hasLength(1));
      expect(cubit.state.errorKey, 'error.network');
    });
  });

  group('deleting the account', () {
    setUp(() => cubit.load());

    test('asks first, and nothing is deleted when the person says no', () {
      cubit.startDelete();
      expect(cubit.state.deletePrompt, DeletePrompt.confirm);
      cubit.cancelDelete();
      expect(cubit.state.deletePrompt, DeletePrompt.none);
      expect(circles.deletions, isEmpty);
    });

    test('an account with no circles is deleted and signed out', () async {
      cubit.startDelete();
      await cubit.confirmDelete();
      expect(circles.deletions.single, const AccountDeletion());
      expect(auth.signOuts, 1);
      expect(cubit.state.signedOut, isTrue);
      expect(cubit.state.deleting, isFalse);
    });

    test('the patient of a circle is asked what happens to it', () async {
      circles.deleted = const Error(PatientChoiceRequiredFailure());
      cubit.startDelete();
      await cubit.confirmDelete();
      expect(cubit.state.deletePrompt, DeletePrompt.patientChoice);
      expect(cubit.state.signedOut, isFalse);
      expect(auth.signOuts, 0);

      circles.deleted = const Success(null);
      await cubit.choosePatient(PatientChoice.keep);
      expect(
        circles.deletions.last,
        const AccountDeletion(patientChoice: PatientChoice.keep),
      );
      expect(cubit.state.signedOut, isTrue);
    });

    test('the only manager of a circle is asked about those circles', () async {
      circles.deleted = const Error(LastManagerFailure());
      cubit.startDelete();
      await cubit.confirmDelete();
      expect(cubit.state.deletePrompt, DeletePrompt.lastManager);

      circles.deleted = const Success(null);
      await cubit.confirmLastManager();
      expect(
        circles.deletions.last,
        const AccountDeletion(deleteLastManagedCircles: true),
      );
      expect(cubit.state.signedOut, isTrue);
    });

    test('the choices are kept across the questions', () async {
      circles.deleted = const Error(PatientChoiceRequiredFailure());
      cubit.startDelete();
      await cubit.confirmDelete();
      circles.deleted = const Error(LastManagerFailure());
      await cubit.choosePatient(PatientChoice.delete);
      expect(cubit.state.deletePrompt, DeletePrompt.lastManager);
      circles.deleted = const Success(null);
      await cubit.confirmLastManager();
      expect(
        circles.deletions.last,
        const AccountDeletion(
          patientChoice: PatientChoice.delete,
          deleteLastManagedCircles: true,
        ),
      );
    });

    test('another failure shows its text and deletes nothing', () async {
      circles.deleted = const Error(NetworkFailure());
      cubit.startDelete();
      await cubit.confirmDelete();
      expect(cubit.state.errorKey, 'error.network');
      expect(cubit.state.deletePrompt, DeletePrompt.none);
      expect(cubit.state.signedOut, isFalse);
      expect(auth.signOuts, 0);
    });
  });
}
