import 'package:app/core/errors/failure.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:multiple_result/multiple_result.dart';

class DeleteAccount {
  const DeleteAccount(this._circles, this._auth);

  final CirclesUseCase _circles;
  final AuthUseCase _auth;

  Future<Result<void, Failure>> call(AccountDeletion deletion) async {
    final result = await _circles.deleteAccount(deletion);
    // The tokens are removed from the phone too
    if (result.isSuccess()) await _auth.signOut();
    return result;
  }
}
