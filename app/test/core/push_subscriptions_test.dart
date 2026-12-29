import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/features/push/data/repositories/push_subscriptions_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PushSubscriptionsImpl', () {
    test('sends the phone and answers whether the server reminds', () async {
      final _Client client = _Client()
        ..answer = <String, Object>{'server_reminders': true};

      final result = await PushSubscriptionsImpl(client)
          .register('phone-1', receives: true);

      expect(result.tryGetSuccess(), isTrue);
      expect(client.sent, <String, Object>{
        'subscription_id': 'phone-1',
        'server_reminders': true,
      });
    });

    test('an answer without a word means the phone reminds itself', () async {
      final result = await PushSubscriptionsImpl(_Client())
          .register('phone-1', receives: true);

      expect(result.tryGetSuccess(), isFalse);
    });

    test('no network is a failure and not an exception', () async {
      final result = await PushSubscriptionsImpl(_Client()..offline = true)
          .register('phone-1', receives: true);

      expect(result.tryGetError(), const NetworkFailure());
    });
  });
}

class _Client extends Fake implements DioClient {
  Object? answer;
  Object? sent;
  bool offline = false;

  @override
  Future<Response<dynamic>> put(String path, {dynamic data}) async {
    final RequestOptions options = RequestOptions(path: path);
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    sent = data;
    return Response<dynamic>(requestOptions: options, data: answer);
  }
}
