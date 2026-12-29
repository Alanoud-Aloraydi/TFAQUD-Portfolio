import 'package:app/core/errors/failure.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:multiple_result/multiple_result.dart';

abstract class AuthRepository {
  Future<Result<CodeRequest, Failure>> requestCode(
    String login, {
    String? verificationId,
  });

  Future<Result<SignInResult, Failure>> verifyCode({
    required String verificationId,
    required String code,
  });

  /// The providers this build can ask who the person is
  Set<IdentityProvider> get providers;

  /// Null when the person closes the sheet of the provider
  Future<Result<SignInResult?, Failure>> signInWith(IdentityProvider provider);

  /// Gives an account from before emails the email of this code
  Future<Result<SignInResult, Failure>> confirmEmail({
    required String verificationId,
    required String code,
  });

  Future<Result<SignInResult, Failure>> agreeToPolicy();

  Future<Result<bool, Failure>> signOut();

  Future<Result<SignInResult?, Failure>> restoreSession();
}
