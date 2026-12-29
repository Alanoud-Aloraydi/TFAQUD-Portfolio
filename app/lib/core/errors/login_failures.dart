import 'package:app/core/errors/failure.dart';

class UsernameNotFoundFailure extends Failure {
  const UsernameNotFoundFailure() : super('auth.username_not_found');
}

class UsernameTakenFailure extends Failure {
  const UsernameTakenFailure() : super('account.username_taken');
}
