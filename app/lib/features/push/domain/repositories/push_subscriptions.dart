import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

abstract interface class PushSubscriptions {
  // Answers whether the server sends the reminders itself
  Future<Result<bool, Failure>> register(
    String subscriptionId, {
    required bool receives,
  });
}
