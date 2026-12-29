import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:multiple_result/multiple_result.dart';

class ManageCircleMembers {
  const ManageCircleMembers(this._circles);

  final CirclesUseCase _circles;

  Future<Result<void, Failure>> invite(String circleId, String typed) {
    final String login = Logins.clean(typed);
    if (!Logins.isValid(login)) {
      return Future.value(const Error(ValidationFailure('auth.login_invalid')));
    }
    return _circles.inviteManager(circleId, login);
  }

  // The tab shows something that no longer holds so it is read again
  bool outdatedBy(Failure? failure) =>
      failure is InvitationUnavailableFailure ||
      failure is LeaveDeletesCircleFailure ||
      failure is NotFoundFailure ||
      failure is ForbiddenFailure;
}
