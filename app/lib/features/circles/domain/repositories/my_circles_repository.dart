import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

abstract class MyCirclesRepository {
  Future<Result<MyCircles, Failure>> getMyCircles();
  String? selectedCircle(String accountId);
  Future<Result<void, Failure>> selectCircle(String accountId, String circleId);

  void forgetNames();
}
