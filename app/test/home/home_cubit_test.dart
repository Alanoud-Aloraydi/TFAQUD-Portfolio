import 'package:app/core/errors/network_failures.dart';

import 'dart:async';

import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/home_fakes.dart';
import '../support/phone_fakes.dart';

HomeCubit _cubit(MyCirclesUseCase useCase, [ShownCircleClock? shown]) =>
    HomeCubit(
      useCase,
      phone: FakeSignedInPhone(),
      photos: FakePhotoCache(),
      shownClock: shown ?? ShownCircleClock(),
    );

void main() {
  group('HomeCubit', () {
    late HomeFakeRepository repository;
    late MyCirclesUseCase useCase;
    late HomeCubit cubit;

    setUp(() {
      repository = HomeFakeRepository();
      useCase = MyCirclesUseCase(repository);
      cubit = _cubit(useCase);
    });

    tearDown(() => cubit.close());

    test("every page reads the selected circle's patient clock", () async {
      final ShownCircleClock shown = ShownCircleClock();
      addTearDown(shown.dispose);
      repository.response = Success(
        homeData(
          circles: const [
            CareCircleSummary(id: 'one', name: 'Riyadh'),
            CareCircleSummary(
              id: 'two',
              name: 'London',
              timeZone: 'Europe/London',
            ),
          ],
        ),
      );
      await cubit.close();
      cubit = _cubit(useCase, shown);

      await cubit.load();
      expect(shown.value.zone, 'Asia/Riyadh');
      await cubit.selectCircle('two');
      expect(shown.value.zone, 'Europe/London');
    });

    test('restores a selection authorized by the current response', () async {
      repository.selections['account-a'] = 'two';
      await cubit.load();
      expect(cubit.state.selectedCircleId, 'two');
      expect(cubit.state.status, HomeStatus.ready);
    });

    test('falls back when the saved circle is no longer accessible', () async {
      repository.selections['account-a'] = 'removed';
      await cubit.load();
      expect(cubit.state.selectedCircleId, 'one');
      expect(repository.selections['account-a'], 'one');
    });

    test(
      'persists the default before another circle changes list order',
      () async {
        await cubit.load();
        repository.response = Success(
          homeData(
            circles: [
              const CareCircleSummary(id: 'new', name: 'A new circle'),
              ...homeData().circles,
            ],
          ),
        );
        await cubit.load();
        expect(cubit.state.selectedCircleId, 'one');
      },
    );

    test(
      'failure to save a default does not hide authorized circles',
      () async {
        repository.saveFails = true;
        await cubit.load();
        expect(cubit.state.status, HomeStatus.ready);
        expect(cubit.state.selectedCircleId, 'one');
      },
    );

    test('empty circles are successful with no selection', () async {
      repository.response = Success(homeData(circles: []));
      await cubit.load();
      expect(cubit.state.status, HomeStatus.ready);
      expect(cubit.state.selectedCircleId, isNull);
    });

    test(
      'selection survives a new home instance for the same account',
      () async {
        await cubit.load();
        await cubit.selectCircle('two');
        await cubit.close();
        cubit = _cubit(MyCirclesUseCase(repository));
        await cubit.load();
        expect(cubit.state.selectedCircleId, 'two');
      },
    );

    test('another account does not inherit the previous selection', () async {
      await cubit.load();
      await cubit.selectCircle('two');
      repository.response = Success(homeData(accountId: 'account-b'));
      await cubit.load();
      expect(cubit.state.selectedCircleId, 'one');
      expect(repository.selections['account-b'], 'one');
    });

    test('ignores an identifier outside the authorized circle list', () async {
      await cubit.load();
      await cubit.selectCircle('unknown');
      expect(cubit.state.selectedCircleId, 'one');
      expect(repository.selections, {'account-a': 'one'});
    });

    test(
      'storage failure keeps the previous selection and reports failure',
      () async {
        await cubit.load();
        repository.saveFails = true;
        await cubit.selectCircle('two');
        expect(cubit.state.selectedCircleId, 'one');
        expect(cubit.state.messageKey, 'home.selection_failed');
      },
    );

    test('failed refresh hides previous data and can be retried', () async {
      await cubit.load();
      repository.response = const Error(NetworkFailure());
      await cubit.load();
      expect(cubit.state.status, HomeStatus.failure);
      expect(cubit.state.data, isNull);
      repository.response = Success(homeData());
      await cubit.load();
      expect(cubit.state.status, HomeStatus.ready);
    });

    test('expired session returns to sign-in with no retained data', () async {
      await cubit.load();
      repository.response = const Error(SessionExpiredFailure());
      await cubit.load();
      expect(cubit.state.status, HomeStatus.signIn);
      expect(cubit.state.data, isNull);
    });

    test('incomplete account goes to the existing onboarding flow', () async {
      repository.response = Success(homeData(profileComplete: false));
      await cubit.load();
      expect(cubit.state.status, HomeStatus.onboarding);
      expect(cubit.state.data, isNull);
    });

    test('an older response cannot replace a newer account load', () async {
      final old = Completer<Result<MyCircles, Failure>>();
      repository.pending = old.future;
      final earlier = cubit.load();
      repository.pending = null;
      repository.response = Success(homeData(accountId: 'account-b'));
      await cubit.load();
      old.complete(Success(homeData()));
      await earlier;
      expect(cubit.state.data!.accountId, 'account-b');
    });

    test('completion after disposal does not emit or throw', () async {
      final pending = Completer<Result<MyCircles, Failure>>();
      repository.pending = pending.future;
      final load = cubit.load();
      await cubit.close();
      pending.complete(Success(homeData()));
      await load;
    });

    group('refresh', () {
      test('keeps the screen while the data loads again', () async {
        await cubit.load();
        final pending = Completer<Result<MyCircles, Failure>>();
        repository.pending = pending.future;
        final refresh = cubit.refresh();
        expect(cubit.state.status, HomeStatus.ready);
        expect(cubit.state.data, isNotNull);
        repository.pending = null;
        pending.complete(
          Success(
            homeData(
              circles: [
                const CareCircleSummary(id: 'one', name: 'Circle one'),
                const CareCircleSummary(id: 'two', name: 'Circle two'),
                const CareCircleSummary(id: 'three', name: 'Circle three'),
              ],
            ),
          ),
        );
        await refresh;
        expect(cubit.state.data!.circles, hasLength(3));
        expect(cubit.state.selectedCircleId, 'one');
      });

      test('keeps the selected circle', () async {
        await cubit.load();
        await cubit.selectCircle('two');
        await cubit.refresh();
        expect(cubit.state.selectedCircleId, 'two');
      });

      test('a failure keeps what is on screen', () async {
        await cubit.load();
        repository.response = const Error(NetworkFailure());
        await cubit.refresh();
        expect(cubit.state.status, HomeStatus.ready);
        expect(cubit.state.data, isNotNull);
      });

      test('an ended session still goes to sign-in', () async {
        await cubit.load();
        repository.response = const Error(SessionExpiredFailure());
        await cubit.refresh();
        expect(cubit.state.status, HomeStatus.signIn);
      });

      test('loads normally when there is nothing on screen yet', () async {
        await cubit.refresh();
        expect(cubit.state.status, HomeStatus.ready);
      });

      test(
        'selects the circle it is asked to select and remembers it',
        () async {
          await cubit.load();
          repository.response = Success(
            homeData(
              circles: [
                ...homeData().circles,
                const CareCircleSummary(id: 'new', name: 'New circle'),
              ],
            ),
          );
          await cubit.refresh(select: 'new');
          expect(cubit.state.selectedCircleId, 'new');
          expect(repository.selections['account-a'], 'new');
        },
      );

      test('ignores a circle to select that is not in the list', () async {
        await cubit.load();
        await cubit.selectCircle('two');
        await cubit.refresh(select: 'unknown');
        expect(cubit.state.selectedCircleId, 'two');
        expect(repository.selections['account-a'], 'two');
      });
    });

    group('circles changed', () {
      test('the home screen loads again and selects the new circle', () async {
        await cubit.load();
        repository.response = Success(
          homeData(
            circles: [
              ...homeData().circles,
              const CareCircleSummary(id: 'new', name: 'New circle'),
            ],
          ),
        );
        useCase.notifyCirclesChanged(select: 'new');
        await pumpEventQueue();
        expect(cubit.state.data!.circles, hasLength(3));
        expect(cubit.state.selectedCircleId, 'new');
      });

      test('a signal without a circle keeps the selection', () async {
        await cubit.load();
        await cubit.selectCircle('two');
        useCase.notifyCirclesChanged();
        await pumpEventQueue();
        expect(cubit.state.selectedCircleId, 'two');
      });

      test('a closed home screen no longer listens', () async {
        await cubit.load();
        await cubit.close();
        useCase.notifyCirclesChanged(select: 'two');
        await pumpEventQueue();
      });
    });
  });
}
