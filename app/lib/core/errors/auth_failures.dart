import 'package:app/core/errors/failure.dart';

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.messageKey = 'error.session_ended']);
}

class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure([super.messageKey = 'error.session_ended']);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure([super.messageKey = 'error.forbidden']);
}
