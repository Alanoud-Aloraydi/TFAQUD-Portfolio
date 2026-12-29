import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/presentation/cubit/send_circle_request_cubit.dart';
import 'package:app/features/circles/presentation/cubit/send_circle_request_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/circles_fakes.dart';

void main() {
  late CirclesFakeRepository circles;
  late SendCircleRequestCubit cubit;

  setUp(() {
    circles = CirclesFakeRepository();
    cubit = SendCircleRequestCubit(CircleRequestsUseCase(circles));
  });

  tearDown(() => cubit.close());

  group('the login', () {
    test('is an email or a username', () {
      for (final String bad in <String>['', 'ab', '9lina', 'نورة', 'a@b']) {
        cubit.loginChanged(bad);
        expect(cubit.state.loginValid, isFalse, reason: 'login "$bad"');
      }
      for (final String good in <String>['noura_50', 'Noura@Example.com ']) {
        cubit.loginChanged(good);
        expect(cubit.state.loginValid, isTrue, reason: 'login "$good"');
      }
    });

    test('a wrong login sends nothing and asks to correct it', () async {
      cubit.loginChanged('12');
      expect(await cubit.send(), isFalse);
      expect(cubit.state.showErrors, isTrue);
      expect(circles.sentRequests, isEmpty);
    });
  });

  group('send', () {
    test('sends the login with the simplified mode and no name', () async {
      cubit.loginChanged('noura@example.com');
      expect(await cubit.send(), isTrue);
      expect(
        circles.sentRequests.single,
        const NewCircleRequest(
          addressee: 'noura@example.com',
          proposedAppMode: CircleAppMode.simplified,
        ),
      );
    });

    test('sends the mode that was chosen', () async {
      cubit.loginChanged('noura@example.com');
      cubit.chooseMode(CircleAppMode.detailed);
      expect(await cubit.send(), isTrue);
      expect(
        circles.sentRequests.single.proposedAppMode,
        CircleAppMode.detailed,
      );
    });

    test('keeps the request the server saved and moves to "sent"', () async {
      cubit.loginChanged('noura@example.com');
      expect(await cubit.send(), isTrue);
      expect(cubit.state.status, SendStatus.sent);
      expect(cubit.state.sent, CirclesFakeRepository.waitingRequest);
    });

    test('a second tap after the request is saved sends nothing', () async {
      cubit.loginChanged('noura@example.com');
      expect(await cubit.send(), isTrue);
      expect(await cubit.send(), isFalse);
      expect(circles.sentRequests, hasLength(1));
      expect(cubit.state.status, SendStatus.sent);
    });

    test('a refusal keeps the form and shows its text', () async {
      cubit.loginChanged('noura@example.com');
      circles.sent = const Error(SelfRequestFailure());
      expect(await cubit.send(), isFalse);
      expect(cubit.state.status, SendStatus.idle);
      expect(cubit.state.errorKey, 'circles.self_request');
      expect(cubit.state.sent, isNull);
      expect(cubit.state.login, 'noura@example.com');
      expect(cubit.state.sessionEnded, isFalse);
    });

    test('typing again clears the refusal', () async {
      cubit.loginChanged('noura@example.com');
      circles.sent = const Error(PatientHasCircleFailure());
      await cubit.send();
      expect(cubit.state.errorKey, 'circles.patient_has_circle');
      cubit.loginChanged('noura@example.co');
      expect(cubit.state.errorKey, isNull);
    });

    test('an ended session is reported', () async {
      cubit.loginChanged('noura@example.com');
      circles.sent = const Error(UnauthorizedFailure());
      expect(await cubit.send(), isFalse);
      expect(cubit.state.sessionEnded, isTrue);
    });

    test('a failure of the network is shown', () async {
      cubit.loginChanged('noura@example.com');
      circles.sent = const Error(NetworkFailure());
      expect(await cubit.send(), isFalse);
      expect(cubit.state.errorKey, 'error.network');
    });
  });
}
