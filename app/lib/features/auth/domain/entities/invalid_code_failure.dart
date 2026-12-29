import 'package:app/core/errors/failure.dart';

class InvalidCodeFailure extends Failure {
  const InvalidCodeFailure() : super('auth.code_wrong');
}
