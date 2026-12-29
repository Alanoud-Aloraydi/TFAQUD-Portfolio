import 'package:app/core/errors/failure.dart';
import 'package:app/core/network/account_endpoints.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/push/domain/repositories/push_subscriptions.dart';
import 'package:multiple_result/multiple_result.dart';

class PushSubscriptionsImpl with RepositoryGuard implements PushSubscriptions {
  const PushSubscriptionsImpl(this._client);

  final DioClient _client;

  @override
  Future<Result<bool, Failure>> register(
    String subscriptionId, {
    required bool receives,
  }) => guard(() async {
    final answer = await _client.put(
      AccountEndpoints.pushSubscription,
      data: <String, Object>{
        'subscription_id': subscriptionId,
        'server_reminders': receives,
      },
    );
    final Object? body = answer.data;
    return body is Map && body['server_reminders'] == true;
  });
}
