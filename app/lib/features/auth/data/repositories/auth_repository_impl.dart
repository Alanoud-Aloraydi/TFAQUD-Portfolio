import 'package:app/core/network/repository_guard.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_exceptions.dart';
import 'package:app/core/errors/storage_failures.dart';
import 'package:app/core/network/api_error_body.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:app/features/auth/data/datasources/identity_prompt.dart';
import 'package:app/features/auth/data/models/account_status_response.dart';
import 'package:app/features/auth/data/models/verify_code_response.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/invalid_code_failure.dart';
import 'package:app/features/auth/domain/entities/sign_in_failures.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:multiple_result/multiple_result.dart';

class AuthRepositoryImpl with RepositoryGuard implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._tokens, this._prompt);

  final BaseAuthRemoteDataSource _remote;
  final TokenStorage _tokens;
  final BaseIdentityPrompt _prompt;

  /// The name Google or Apple gave which the profile page starts from
  PersonName? _name;

  /// The policy the person is shown and agrees to
  String _policyVersion = '';

  @override
  Set<IdentityProvider> get providers => _prompt.providers;

  @override
  Future<Result<CodeRequest, Failure>> requestCode(
    String login, {
    String? verificationId,
  }) => guard(
    () => _remote.requestCode(login, verificationId: verificationId),
    failure: _signInFailure,
  );

  @override
  Future<Result<SignInResult, Failure>> verifyCode({
    required String verificationId,
    required String code,
  }) => guard(() async {
    _name = null;
    return _start(
      await _remote.verifyCode(verificationId: verificationId, code: code),
    );
  }, failure: _signInFailure);

  @override
  Future<Result<SignInResult?, Failure>> signInWith(
    IdentityProvider provider,
  ) => guard(() async {
    final IdentityProof? proof = await _prompt.ask(provider);
    if (proof == null) return null;
    final VerifyCodeResponse response = await _remote.signInWith(proof);
    _name = proof.name;
    return _start(response);
  }, failure: _signInFailure);

  @override
  Future<Result<SignInResult, Failure>> confirmEmail({
    required String verificationId,
    required String code,
  }) => guard(
    () async => _result(
      await _remote.confirmEmail(verificationId: verificationId, code: code),
    ),
    failure: _signInFailure,
  );

  @override
  Future<Result<SignInResult, Failure>> agreeToPolicy() => guard(() async {
    try {
      return _result(await _remote.agreeToPolicy(_policyVersion));
    } on DioException catch (error) {
      // The next try agrees to the version of today
      if (apiErrorCodeOf(error) == ApiErrorCodes.policyChanged) {
        _result(await _remote.checkSession());
      }
      rethrow;
    }
  }, failure: _signInFailure);

  Future<SignInResult> _start(VerifyCodeResponse response) async {
    await _tokens.saveTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );
    return _result(response.account);
  }

  SignInResult _result(AccountStatusResponse account) {
    _policyVersion = account.policyVersion;
    return account.toEntity(name: _name);
  }

  // The phone forgets the session even when the server does not answer
  @override
  Future<Result<bool, Failure>> signOut() async {
    final int revision = _tokens.revision;
    final Result<bool, Failure> ended = await guard(() async {
      await _remote.signOut();
      return true;
    });
    final Result<void, Failure> cleared = await guard(
      () => _tokens.clear(expectedRevision: revision),
      failure: (_) => const StorageFailure('auth.sign_out_failed'),
    );
    return switch (cleared.tryGetError()) {
      final Failure failure => Error(failure),
      null => ended,
    };
  }

  @override
  Future<Result<SignInResult?, Failure>> restoreSession() async {
    final Result<SignInResult?, Failure> restored = await guard(() async {
      if (!await _signedIn()) return null;
      return _result(await _remote.checkSession());
    });
    if (restored.isSuccess()) return restored;
    // A refused session has already cleared its tokens
    final Result<bool, Failure> signedIn = await guard(
      _signedIn,
      failure: (_) => const StorageFailure(),
    );
    return signedIn.when(
      (stays) => stays ? restored : const Success(null),
      Error.new,
    );
  }

  Future<bool> _signedIn() async =>
      (await _tokens.readAccessToken())?.isNotEmpty ?? false;
}

Failure _signInFailure(Object error) {
  if (error is IdentityException) return const IdentityFailure();
  return switch (apiErrorCodeOf(error)) {
    ApiErrorCodes.invalidCode => const InvalidCodeFailure(),
    ApiErrorCodes.codeExpired => const CodeExpiredFailure(),
    ApiErrorCodes.tooManyAttempts => const TooManyAttemptsFailure(),
    ApiErrorCodes.tooManyCodes => const TooManyCodesFailure(),
    ApiErrorCodes.resendWait => ResendWaitFailure(
      apiRetryAfterOf(error) ?? SignInFailureDefaults.resendWaitSeconds,
    ),
    ApiErrorCodes.verificationNotFound ||
    ApiErrorCodes.codeAlreadyUsed => const StartAgainFailure(),
    ApiErrorCodes.emailUnavailable => const EmailUnavailableFailure(),
    ApiErrorCodes.emailTaken => const EmailTakenFailure(),
    ApiErrorCodes.emailCodeNeeded => const EmailCodeNeededFailure(),
    ApiErrorCodes.identityRejected ||
    ApiErrorCodes.identityUnavailable => const IdentityFailure(),
    ApiErrorCodes.policyChanged => const PolicyChangedFailure(),
    _ => FailureExceptions.getException(error),
  };
}
