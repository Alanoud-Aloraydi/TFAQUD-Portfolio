import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

typedef RemotePushObserver = void Function(String? subscriptionId);

abstract interface class RemotePush {
  Future<void> initialize();

  Future<Result<void, Failure>> signIn(String accountId);

  Future<Result<void, Failure>> signOut();

  String? get subscriptionId;

  bool get receivesPushes;

  void addSubscriptionObserver(RemotePushObserver observer);

  void removeSubscriptionObserver(RemotePushObserver observer);

  Future<bool> requestPermission();

  Future<void> setWanted(bool wanted);

  Stream<String> get taps;
}

bool isRegisteredSubscription(String? subscriptionId) =>
    subscriptionId != null &&
    subscriptionId.isNotEmpty &&
    !subscriptionId.startsWith('local-');

class NoRemotePush implements RemotePush {
  const NoRemotePush();

  @override
  Future<void> initialize() async {}

  @override
  Future<Result<void, Failure>> signIn(String accountId) async =>
      const Success(null);

  @override
  Future<Result<void, Failure>> signOut() async => const Success(null);

  @override
  String? get subscriptionId => null;

  @override
  bool get receivesPushes => false;

  @override
  void addSubscriptionObserver(RemotePushObserver observer) {}

  @override
  void removeSubscriptionObserver(RemotePushObserver observer) {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> setWanted(bool wanted) async {}

  @override
  Stream<String> get taps => const Stream<String>.empty();
}
