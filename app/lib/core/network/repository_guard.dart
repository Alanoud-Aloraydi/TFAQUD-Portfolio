import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_exceptions.dart';
import 'package:multiple_result/multiple_result.dart';

/// Turns what a call throws into the failure the app speaks of
mixin RepositoryGuard {
  Future<Result<T, Failure>> guard<T>(
    Future<T> Function() operation, {
    Failure Function(Object error) failure = FailureExceptions.getException,
  }) async {
    try {
      return Success(await operation());
    } catch (error) {
      return Error(failure(error));
    }
  }
}
