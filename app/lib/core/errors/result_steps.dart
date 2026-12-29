import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

typedef Take = T Function<T>(Result<T, Failure> result);

// Runs reads one after another and answers with the first failure among them
Future<Result<T, Failure>> stepByStep<T>(
  Future<T> Function(Take take) steps,
) async {
  try {
    return Success(await steps(_take));
  } on _Stopped catch (stopped) {
    return Error(stopped.failure);
  }
}

T _take<T>(Result<T, Failure> result) => switch (result) {
  Success(:final success) => success,
  Error(:final error) => throw _Stopped(error),
};

class _Stopped implements Exception {
  const _Stopped(this.failure);

  final Failure failure;
}
