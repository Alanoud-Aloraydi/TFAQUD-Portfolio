import 'package:app/core/errors/failure.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/repositories/auth_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class AuthUseCase {
  AuthUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<CodeRequest, Failure>> requestCode(
    String login, {
    String? verificationId,
  }) => _repository.requestCode(login, verificationId: verificationId);

  Future<Result<SignInResult, Failure>> verifyCode({
    required String verificationId,
    required String code,
  }) => _repository.verifyCode(verificationId: verificationId, code: code);

  Set<IdentityProvider> get providers => _repository.providers;

  Future<Result<SignInResult?, Failure>> signInWith(
    IdentityProvider provider,
  ) => _repository.signInWith(provider);

  Future<Result<SignInResult, Failure>> confirmEmail({
    required String verificationId,
    required String code,
  }) => _repository.confirmEmail(verificationId: verificationId, code: code);

  Future<Result<SignInResult, Failure>> agreeToPolicy() =>
      _repository.agreeToPolicy();

  Future<Result<bool, Failure>> signOut() => _repository.signOut();

  Future<Result<SignInResult?, Failure>> restoreSession() =>
      _repository.restoreSession();
}
