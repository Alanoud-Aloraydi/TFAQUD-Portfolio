import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/invalid_birth_date_failure.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/auth_fakes.dart';

void main() {
  group('OnboardingCubit', () {
    late OfflineProfileRepository repository;
    late OnboardingCubit cubit;

    setUp(() {
      repository = OfflineProfileRepository();
      cubit = OnboardingCubit(ProfileUseCase(repository));
    });

    tearDown(() => cubit.close());

    void typeNames() {
      cubit
        ..firstNameChanged(' Reem ')
        ..lastNameChanged('Alahmadi')
        ..displayNameChanged('Reem')
        ..usernameChanged('@Reem_90 ');
    }

    test(
      'the names alone are not enough: the birth date and city are asked',
      () async {
        typeNames();

        final bool saved = await cubit.saveProfile();

        expect(saved, isFalse);
        expect(cubit.state.showErrors, isTrue);
        expect(repository.saved, isEmpty);
      },
    );

    test('saves the names with the birth date and city', () async {
      typeNames();
      cubit
        ..birthDateChanged(DateTime(1990, 3, 4))
        ..cityChanged('الرياض');

      final bool saved = await cubit.saveProfile();

      expect(saved, isTrue);
      expect(cubit.state.status, OnboardingStatus.idle);
      expect(
        repository.saved.single,
        ProfileChanges(
          firstName: 'Reem',
          lastName: 'Alahmadi',
          displayName: 'Reem',
          birthDate: DateTime(1990, 3, 4),
          city: 'الرياض',
          username: 'reem_90',
        ),
      );
    });

    void fillEverything() {
      typeNames();
      cubit
        ..birthDateChanged(DateTime(1990, 3, 4))
        ..cityChanged('الرياض');
    }

    test('a username the server would refuse is not sent', () async {
      fillEverything();
      for (final String wrong in <String>['', 'ab', '9lina', 'ريم', 'a b!']) {
        cubit.usernameChanged(wrong);
        expect(await cubit.saveProfile(), isFalse, reason: wrong);
      }
      expect(repository.saved, isEmpty);
    });

    test('the phone is optional but never half written', () async {
      fillEverything();
      cubit.phoneChanged('5012');
      expect(await cubit.saveProfile(), isFalse);

      cubit.phoneChanged('501234567');
      expect(await cubit.saveProfile(), isTrue);
      expect(repository.saved.single.phoneNumber, '+966501234567');
    });

    test('an ended sign-in sets sessionEnded and shows no error', () async {
      repository.result = const Error(SessionExpiredFailure());
      fillEverything();

      final bool saved = await cubit.saveProfile();

      expect(saved, isFalse);
      expect(cubit.state.sessionEnded, isTrue);
      expect(cubit.state.errorKey, isNull);
    });

    test('any other failure keeps the answers and shows its message', () async {
      repository.result = const Error(InvalidBirthDateFailure());
      fillEverything();

      await cubit.saveProfile();

      expect(cubit.state.sessionEnded, isFalse);
      expect(cubit.state.errorKey, 'common.invalid_birth_date');
      expect(cubit.state.firstName, ' Reem ');
      expect(cubit.state.status, OnboardingStatus.idle);
    });
  });
}
