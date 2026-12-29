import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/repositories/my_circles_repository.dart';
import 'package:multiple_result/multiple_result.dart';

class MyCirclesUseCase {
  MyCirclesUseCase(this._repository);

  final MyCirclesRepository _repository;
  final StreamController<String?> _changes =
      StreamController<String?>.broadcast();

  Stream<String?> get changes => _changes.stream;

  void notifyCirclesChanged({String? select}) {
    if (!_changes.isClosed) _changes.add(select);
  }

  Future<Result<MyCircles, Failure>> getMyCircles() =>
      _repository.getMyCircles();

  String? selectedCircle(String accountId) =>
      _repository.selectedCircle(accountId);

  Future<Result<void, Failure>> selectCircle(
    String accountId,
    String circleId,
  ) => _repository.selectCircle(accountId, circleId);

  void forgetNames() => _repository.forgetNames();
}
