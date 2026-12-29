import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/repositories/my_circles_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

MyCircles homeData({
  String accountId = 'account-a',
  bool profileComplete = true,
  List<CareCircleSummary> circles = const [
    CareCircleSummary(id: 'one', name: 'Circle one'),
    CareCircleSummary(id: 'two', name: 'Circle two'),
  ],
}) => MyCircles(
  accountId: accountId,
  displayName: 'Nora',
  profileComplete: profileComplete,
  circles: circles,
);

class HomeFakeRepository extends Fake implements MyCirclesRepository {
  Result<MyCircles, Failure> response = Success(homeData());
  Future<Result<MyCircles, Failure>>? pending;
  final selections = <String, String>{};
  bool saveFails = false;

  @override
  Future<Result<MyCircles, Failure>> getMyCircles() async =>
      pending ?? response;

  @override
  String? selectedCircle(String accountId) => selections[accountId];

  @override
  Future<Result<void, Failure>> selectCircle(
    String accountId,
    String circleId,
  ) async {
    if (saveFails) return const Error(CacheFailure('home.selection_failed'));
    selections[accountId] = circleId;
    return const Success(null);
  }

  int forgotten = 0;

  @override
  void forgetNames() => forgotten++;
}
