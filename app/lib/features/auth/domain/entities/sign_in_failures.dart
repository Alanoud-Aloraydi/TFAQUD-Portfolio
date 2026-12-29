import 'package:app/core/errors/failure.dart';

class CodeExpiredFailure extends Failure {
  const CodeExpiredFailure() : super('auth.code_expired');
}

class TooManyAttemptsFailure extends Failure {
  const TooManyAttemptsFailure() : super('auth.too_many_attempts');
}

class TooManyCodesFailure extends Failure {
  const TooManyCodesFailure() : super('auth.too_many_codes');
}

class ResendWaitFailure extends Failure {
  const ResendWaitFailure(this.seconds) : super('auth.resend_wait');

  final int seconds;

  @override
  List<Object?> get props => [messageKey, seconds];
}

abstract final class SignInFailureDefaults {
  static const int resendWaitSeconds = 30;
}

class StartAgainFailure extends Failure {
  const StartAgainFailure() : super('auth.start_again');
}

class EmailUnavailableFailure extends Failure {
  const EmailUnavailableFailure() : super('auth.email_unavailable');
}

class EmailTakenFailure extends Failure {
  const EmailTakenFailure() : super('auth.email_taken');
}

/// The provider did not vouch for the email so a code must
class EmailCodeNeededFailure extends Failure {
  const EmailCodeNeededFailure() : super('auth.email_code_needed');
}

class IdentityFailure extends Failure {
  const IdentityFailure() : super('auth.identity_failed');
}

class PolicyChangedFailure extends Failure {
  const PolicyChangedFailure() : super('auth.policy_changed');
}
