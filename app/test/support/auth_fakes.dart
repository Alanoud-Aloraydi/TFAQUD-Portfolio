import 'package:app/core/errors/failure.dart';
import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/account/domain/repositories/profile_repository.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/repositories/auth_repository.dart';
import 'package:multiple_result/multiple_result.dart';

/// Signs anyone in without a server
class OfflineAuthRepository implements AuthRepository {
  int signOuts = 0;

  /// The answer of every way in and of the agreement
  Result<SignInResult, Failure> result = const Success(
    SignInResult(needsProfile: false),
  );

  /// True when the person closes the sheet of Google or Apple
  bool sheetClosed = false;

  /// What was called in order
  final List<String> calls = <String>[];

  @override
  Set<IdentityProvider> providers = const <IdentityProvider>{};

  @override
  Future<Result<CodeRequest, Failure>> requestCode(
    String login, {
    String? verificationId,
  }) async => const Success(
    CodeRequest(verificationId: 'verification-id', resendAfterSeconds: 30),
  );

  @override
  Future<Result<SignInResult, Failure>> verifyCode({
    required String verificationId,
    required String code,
  }) async {
    calls.add('verify');
    return result;
  }

  @override
  Future<Result<SignInResult, Failure>> confirmEmail({
    required String verificationId,
    required String code,
  }) async {
    calls.add('confirm');
    return result;
  }

  @override
  Future<Result<SignInResult?, Failure>> signInWith(
    IdentityProvider provider,
  ) async {
    calls.add(provider.name);
    if (sheetClosed) return const Success(null);
    return result.when(Success.new, Error.new);
  }

  @override
  Future<Result<SignInResult, Failure>> agreeToPolicy() async {
    calls.add('agree');
    return result;
  }

  @override
  Future<Result<bool, Failure>> signOut() async {
    signOuts++;
    return const Success(true);
  }

  @override
  Future<Result<SignInResult?, Failure>> restoreSession() async =>
      const Success(SignInResult(needsProfile: false));
}

class OfflineProfileRepository implements ProfileRepository {
  final List<ProfileChanges> saved = <ProfileChanges>[];

  Result<void, Failure> result = const Success(null);

  @override
  Future<Result<void, Failure>> saveProfile(ProfileChanges changes) async {
    saved.add(changes);
    return result;
  }
}
