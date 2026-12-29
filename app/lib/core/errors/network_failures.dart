import 'package:app/core/errors/failure.dart';

class ServerFailure extends Failure {
  const ServerFailure([super.messageKey = 'error.server']);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.messageKey = 'error.network']);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure([super.messageKey = 'error.timeout']);
}

class TooManyRequestsFailure extends Failure {
  const TooManyRequestsFailure([super.messageKey = 'error.too_many_requests']);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.messageKey = 'error.resource_not_found']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.messageKey = 'error.unknown']);
}

class CancelledFailure extends Failure {
  const CancelledFailure([super.messageKey = 'error.unknown']);
}
