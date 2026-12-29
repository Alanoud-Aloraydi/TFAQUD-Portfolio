import 'package:app/core/errors/failure.dart';

class InvalidBirthDateFailure extends Failure {
  const InvalidBirthDateFailure() : super('common.invalid_birth_date');
}

class TooYoungFailure extends Failure {
  const TooYoungFailure() : super('common.too_young');
}

bool isBirthDateError(String? messageKey) =>
    messageKey == 'common.invalid_birth_date' ||
    messageKey == 'common.too_young';
