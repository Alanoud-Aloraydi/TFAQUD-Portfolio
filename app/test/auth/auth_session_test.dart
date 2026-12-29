import 'dart:async';

import 'package:app/core/storage/token_storage.dart';
import 'package:app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:app/features/auth/data/datasources/identity_prompt.dart';
import 'package:app/features/auth/data/models/account_status_response.dart';
import 'package:app/features/auth/data/models/verify_code_response.dart';
import 'package:app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_failures.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/features/auth/presentation/cubit/splash_cubit.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens extends Fake implements TokenStorage {
  @override
  int revision = 0;
  String? access = 'access';
  String? refresh = 'refresh';
  bool unavailable = false;
  bool clearFails = false;

  @override
  Future<String?> readAccessToken() async {
    if (unavailable) throw Exception('Storage unavailable');
    return access;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear({int? expectedRevision}) async {
    if (expectedRevision != null && revision != expectedRevision) return;
    if (clearFails) throw Exception('Storage unavailable');
    revision++;
    access = null;
    refresh = null;
  }
}

class _Remote extends Fake implements BaseAuthRemoteDataSource {
  AccountStatusResponse account = const AccountStatusResponse(
    profileComplete: true,
    appMode: CircleAppMode.detailed,
  );
  Exception? failure;
  Future<void> Function()? beforeCheck;
  int checks = 0;

  @override
  Future<AccountStatusResponse> checkSession() async {
    checks++;
    await beforeCheck?.call();
    final Exception? error = failure;
    if (error != null) throw error;
    return account;
  }

  /// The versions the person agreed to
  final List<String> agreed = <String>[];
  Exception? refusal;

  @override
  Future<AccountStatusResponse> agreeToPolicy(String version) async {
    agreed.add(version);
    final Exception? error = refusal;
    if (error != null) throw error;
    return const AccountStatusResponse(profileComplete: false);
  }

  @override
  Future<VerifyCodeResponse> signInWith(IdentityProof proof) async =>
      VerifyCodeResponse(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
        account: account,
      );

  @override
  Future<void> signOut() async {
    final Exception? error = failure;
    if (error != null) throw error;
  }
}

class _Prompt implements BaseIdentityPrompt {
  IdentityProof? proof = const IdentityProof(
    provider: IdentityProvider.apple,
    idToken: 'token',
    name: (first: 'Lina', last: 'Salem'),
  );
  Exception? failure;

  @override
  Set<IdentityProvider> get providers => const <IdentityProvider>{
    IdentityProvider.apple,
  };

  @override
  Future<IdentityProof?> ask(IdentityProvider provider) async {
    final Exception? error = failure;
    if (error != null) throw error;
    return proof;
  }
}

DioException _refused(String code, int status) {
  final RequestOptions options = RequestOptions(path: '/accounts/me/policy');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: <String, Object?>{
        'error': <String, Object?>{'code': code},
      },
    ),
  );
}

void main() {
  group('AuthSession', () {
    late _Tokens tokens;
    late _Remote remote;
    late _Prompt prompt;
    late AuthRepositoryImpl repository;
    late SplashCubit splash;

    setUp(() {
      tokens = _Tokens();
      remote = _Remote();
      prompt = _Prompt();
      repository = AuthRepositoryImpl(remote, tokens, prompt);
      splash = SplashCubit(AuthUseCase(repository));
      addTearDown(splash.close);
    });

    test('a complete account resumes without another sign-in', () async {
      await splash.decide();
      expect(splash.state, StartDestination.home);
      expect(remote.checks, 1);
    });

    test('an older answer does not overwrite the latest one', () async {
      final Completer<void> gate = Completer<void>();
      int calls = 0;
      remote.beforeCheck = () async {
        if (calls++ == 0) await gate.future;
      };
      final Future<void> first = splash.decide();
      await splash.decide();
      expect(splash.state, StartDestination.home);
      remote.account = const AccountStatusResponse(profileComplete: false);
      gate.complete();
      await first;
      expect(splash.state, StartDestination.home);
    });

    test('a simplified-mode account resumes to its own home', () async {
      remote.account = const AccountStatusResponse(
        profileComplete: true,
        appMode: CircleAppMode.simplified,
      );
      await splash.decide();
      expect(splash.state, StartDestination.simplifiedHome);
    });

    test('an incomplete profile resumes onboarding after reopening', () async {
      remote.account = const AccountStatusResponse(
        profileComplete: false,
        appMode: CircleAppMode.detailed,
      );
      await splash.decide();
      expect(splash.state, StartDestination.onboarding);
    });

    test('the consent comes before everything else', () async {
      remote.account = const AccountStatusResponse(
        profileComplete: false,
        policyAccepted: false,
        hasEmail: false,
      );
      await splash.decide();
      expect(splash.state, StartDestination.agreement);
    });

    test('an account with no email is asked for one until later', () async {
      remote.account = const AccountStatusResponse(
        profileComplete: true,
        hasEmail: false,
        appMode: CircleAppMode.simplified,
      );
      await splash.decide();
      expect(splash.state, StartDestination.addEmail);

      final SplashCubit later = SplashCubit(
        AuthUseCase(repository),
        emailLater: true,
      );
      addTearDown(later.close);
      await later.decide();
      expect(later.state, StartDestination.simplifiedHome);
    });

    test('agreeing sends the version the server asked for', () async {
      remote.account = const AccountStatusResponse(
        profileComplete: false,
        policyAccepted: false,
        policyVersion: '2026-12-28',
      );
      await splash.decide();

      final result = await repository.agreeToPolicy();

      expect(remote.agreed, <String>['2026-12-28']);
      expect(
        result.tryGetSuccess()?.destination(),
        StartDestination.onboarding,
      );
    });

    test('a policy that just changed is agreed to on the next try', () async {
      remote
        ..account = const AccountStatusResponse(
          profileComplete: true,
          policyVersion: 'new',
        )
        ..refusal = _refused('policy_changed', 409);

      final result = await repository.agreeToPolicy();
      expect(result.tryGetError(), isA<PolicyChangedFailure>());

      remote.refusal = null;
      await repository.agreeToPolicy();
      expect(remote.agreed.last, 'new');
    });

    test('Apple starts a session and gives the name to the profile', () async {
      remote.account = const AccountStatusResponse(profileComplete: false);

      final result = await repository.signInWith(IdentityProvider.apple);

      expect(tokens.access, 'new-access');
      expect(result.tryGetSuccess()?.name, (first: 'Lina', last: 'Salem'));
    });

    test('a closed sheet changes nothing', () async {
      prompt.proof = null;
      final result = await repository.signInWith(IdentityProvider.apple);

      expect(result.isSuccess(), isTrue);
      expect(result.tryGetSuccess(), isNull);
      expect(tokens.access, 'access');
    });

    test('a provider that fails has its own message', () async {
      prompt.failure = const IdentityException('no token');
      final result = await repository.signInWith(IdentityProvider.apple);

      expect(result.tryGetError(), isA<IdentityFailure>());
    });

    test('without stored tokens the provider is not called', () async {
      await tokens.clear();
      await splash.decide();
      expect(splash.state, StartDestination.signIn);
      expect(remote.checks, 0);
    });

    test('an unavailable server preserves tokens and supports retry', () async {
      remote.failure = DioException.connectionError(
        requestOptions: RequestOptions(path: '/auth/session'),
        reason: 'Offline',
      );
      await splash.decide();
      expect(splash.state, StartDestination.unavailable);
      expect(tokens.access, 'access');
      remote.failure = null;
      await splash.decide();
      expect(splash.state, StartDestination.home);
    });

    test(
      'a revoked session cleared by the interceptor requires sign-in',
      () async {
        remote.beforeCheck = tokens.clear;
        remote.failure = DioException(
          requestOptions: RequestOptions(path: '/auth/session'),
        );
        await splash.decide();
        expect(splash.state, StartDestination.signIn);
      },
    );

    test('unavailable secure storage produces a retryable state', () async {
      tokens.unavailable = true;
      await splash.decide();
      expect(splash.state, StartDestination.unavailable);
    });

    test('restoration preserves simplified account mode', () async {
      remote.account = const AccountStatusResponse(
        profileComplete: true,
        appMode: CircleAppMode.simplified,
      );
      final result = await repository.restoreSession();
      result.when(
        (account) => expect(account?.appMode, CircleAppMode.simplified),
        (_) => fail('Session restoration failed'),
      );
    });

    for (final bool confirmed in <bool>[true, false]) {
      test(
        'logout clears tokens and reports confirmation=$confirmed',
        () async {
          if (!confirmed) remote.failure = Exception('Server unavailable');
          final AuthCubit cubit = AuthCubit(AuthUseCase(repository));
          addTearDown(cubit.close);
          await cubit.signOut();
          expect(tokens.access, isNull);
          expect(tokens.refresh, isNull);
          expect(cubit.state, AuthSignedOutState(serverConfirmed: confirmed));
        },
      );
    }

    test('invalid API profile state is rejected', () {
      expect(
        () => AccountStatusResponse.fromJson(<String, Object>{
          'profile_complete': true,
          'app_mode': 'unexpected',
        }),
        throwsFormatException,
      );
    });

    test('failed token removal does not claim a local logout', () async {
      tokens.clearFails = true;
      final AuthCubit cubit = AuthCubit(AuthUseCase(repository));
      addTearDown(cubit.close);
      await cubit.signOut();
      expect(tokens.access, 'access');
      expect(
        cubit.state,
        const AuthErrorState(messageKey: 'auth.sign_out_failed'),
      );
    });
  });
}
