import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/invalid_code_failure.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_failures.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:app/features/auth/presentation/cubit/sign_in_state.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/auth_fakes.dart';

class _Auth extends OfflineAuthRepository {
  final List<({String login, String? id})> requests =
      <({String login, String? id})>[];

  Completer<void>? gate;

  Result<CodeRequest, Failure> codeResult = const Success(
    CodeRequest(verificationId: 'v1', resendAfterSeconds: 30),
  );

  @override
  Future<Result<CodeRequest, Failure>> requestCode(
    String login, {
    String? verificationId,
  }) async {
    requests.add((login: login, id: verificationId));
    await gate?.future;
    return codeResult;
  }
}

void main() {
  late _Auth auth;
  late DateTime now;
  late SignInCubit cubit;

  setUp(() {
    auth = _Auth();
    now = DateTime.utc(2026, 1, 1, 12);
    cubit = SignInCubit(AuthUseCase(auth), clock: () => now);
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
  });

  Future<void> sent() async {
    cubit.loginChanged('lina@example.com');
    await cubit.sendCode();
  }

  group('sending the code', () {
    test('a login that is not valid sends nothing', () async {
      cubit.loginChanged('12');
      expect(await cubit.sendCode(), isFalse);
      expect(cubit.state.showLoginError, isTrue);
      expect(auth.requests, isEmpty);
    });

    test('sends the clean login and keeps the request id', () async {
      cubit.loginChanged(' Lina@Example.com ');
      expect(await cubit.sendCode(), isTrue);
      expect(auth.requests.single, (login: 'lina@example.com', id: null));
      expect(cubit.state.status, SignInStatus.codeSent);
      expect(cubit.state.verificationId, 'v1');
      expect(cubit.state.resendSeconds, 30);
    });

    test('a second tap while sending sends nothing more', () async {
      auth.gate = Completer<void>();
      cubit.loginChanged('lina@example.com');
      final Future<bool> first = cubit.sendCode();
      expect(await cubit.sendCode(), isFalse);
      auth.gate!.complete();
      expect(await first, isTrue);
      expect(auth.requests, hasLength(1));
    });

    test('a refusal shows its message and starts no countdown', () async {
      auth.codeResult = const Error(TooManyCodesFailure());
      await sent();
      expect(cubit.state.status, SignInStatus.idle);
      expect(cubit.state.errorKey, 'auth.too_many_codes');
      expect(cubit.state.resendSeconds, 0);
    });

    testWidgets('resend_wait starts the countdown it names', (
      WidgetTester tester,
    ) async {
      auth.codeResult = const Error(ResendWaitFailure(75));
      await sent();
      expect(cubit.state.errorKey, 'auth.resend_wait');
      expect(cubit.state.resendSeconds, 75);
      await cubit.close();
    });

    test('the answer for a login the user left is dropped', () async {
      auth.gate = Completer<void>();
      cubit.loginChanged('lina@example.com');
      final Future<bool> pending = cubit.sendCode();
      cubit.backToLogin();
      auth.gate!.complete();
      expect(await pending, isFalse);
      expect(cubit.state.status, SignInStatus.idle);
      expect(cubit.state.verificationId, isNull);
    });
  });

  group('the resend countdown', () {
    testWidgets('counts down from the clock, one second at a time', (
      WidgetTester tester,
    ) async {
      await sent();
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.resendSeconds, 29);
      await cubit.close();
    });

    testWidgets('shows the true wait after the phone slept', (
      WidgetTester tester,
    ) async {
      await sent();
      now = now.add(const Duration(seconds: 20));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.resendSeconds, 10);
      await cubit.close();
    });

    testWidgets('a phone clock moved back does not lengthen the wait', (
      WidgetTester tester,
    ) async {
      await sent();
      now = now.subtract(const Duration(hours: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.resendSeconds, 30);
      await cubit.close();
    });

    testWidgets('ends at zero, then a resend stays in the same request', (
      WidgetTester tester,
    ) async {
      await sent();
      expect(await cubit.resendCode(), isFalse);
      now = now.add(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.resendSeconds, 0);
      expect(await cubit.resendCode(), isTrue);
      expect(auth.requests.last.id, 'v1');
      await cubit.close();
    });

    testWidgets('closing the cubit stops the timer', (
      WidgetTester tester,
    ) async {
      await sent();
      await cubit.close();
    });
  });

  group('checking the code', () {
    test('a short code is refused without asking the server', () async {
      await sent();
      cubit.codeChanged('123');
      expect(await cubit.verify(), isFalse);
      expect(cubit.state.errorKey, 'auth.code_incomplete');
      expect(auth.calls, isEmpty);
    });

    test('a wrong code clears the boxes and keeps the request', () async {
      await sent();
      auth.result = const Error(InvalidCodeFailure());
      cubit.codeChanged('123456');
      expect(await cubit.verify(), isFalse);
      expect(cubit.state.code, isEmpty);
      expect(cubit.state.errorKey, 'auth.code_wrong');
      expect(cubit.state.verificationId, 'v1');
      expect(cubit.state.status, SignInStatus.codeSent);
    });

    test('the third wrong code closes the request', () async {
      await sent();
      auth.result = const Error(TooManyAttemptsFailure());
      cubit.codeChanged('123456');
      await cubit.verify();
      expect(cubit.state.verificationId, isNull);
      cubit.codeChanged('123456');
      await cubit.verify();
      expect(cubit.state.errorKey, 'auth.start_again');
      expect(auth.calls, <String>['verify']);
    });

    test('a correct code reports where to go, once', () async {
      await sent();
      auth.result = const Success(
        SignInResult(needsProfile: true, appMode: CircleAppMode.simplified),
      );
      cubit.codeChanged('123456');
      expect(await cubit.verify(), isTrue);
      expect(cubit.state.status, SignInStatus.verified);
      expect(cubit.state.result?.needsProfile, isTrue);
      expect(cubit.state.result?.appMode, CircleAppMode.simplified);
      expect(await cubit.verify(), isFalse);
      expect(auth.calls, <String>['verify']);
    });

    test('going back forgets the request and the code', () async {
      await sent();
      cubit.codeChanged('123456');
      cubit.backToLogin();
      expect(cubit.state.verificationId, isNull);
      expect(cubit.state.code, isEmpty);
      expect(cubit.state.resendSeconds, 0);
      expect(cubit.state.login, 'lina@example.com');
    });
  });

  group('adding an email to an account from before emails', () {
    test('a username is not enough', () async {
      cubit.loginChanged('lina_90');
      expect(await cubit.sendCode(addingEmail: true), isFalse);
      expect(cubit.state.showLoginError, isTrue);
    });

    test('the code confirms the email and starts no other session', () async {
      cubit.loginChanged('lina@example.com');
      expect(await cubit.sendCode(addingEmail: true), isTrue);
      cubit.codeChanged('123456');

      expect(await cubit.verify(), isTrue);
      expect(auth.calls, <String>['confirm']);
    });
  });

  group('Google and Apple', () {
    test('a person they vouch for is signed in', () async {
      expect(await cubit.signInWith(IdentityProvider.google), isTrue);
      expect(cubit.state.status, SignInStatus.verified);
      expect(cubit.state.result, const SignInResult(needsProfile: false));
      expect(auth.calls, <String>['google']);
    });

    test('closing their sheet shows no error', () async {
      auth.sheetClosed = true;
      expect(await cubit.signInWith(IdentityProvider.apple), isFalse);
      expect(cubit.state.status, SignInStatus.idle);
      expect(cubit.state.errorKey, isNull);
    });

    test('a refusal is said and the email way stays open', () async {
      auth.result = const Error(EmailCodeNeededFailure());
      expect(await cubit.signInWith(IdentityProvider.google), isFalse);
      expect(cubit.state.errorKey, 'auth.email_code_needed');
      await sent();
      expect(cubit.state.status, SignInStatus.codeSent);
    });
  });
}
