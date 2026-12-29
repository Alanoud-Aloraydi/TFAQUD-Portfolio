import 'package:app/features/push/domain/repositories/push_subscriptions.dart';

import 'dart:async';

import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';

class PushRegistration {
  PushRegistration(
    this._phone, {
    this._remote = const NoRemotePush(),
    this._subscriptions,
    this._onServerReminds,
  });

  final PhoneNotifications _phone;

  final RemotePush _remote;

  final PushSubscriptions? _subscriptions;

  final Future<void> Function(bool reminds)? _onServerReminds;

  RemotePushObserver? _observer;

  String? _sent;

  Future<void> start({required String accountId}) async {
    // Unreachable is left for the next start which signs in again
    await _remote.signIn(accountId);
    _sent = null;
    if (_observer == null) {
      final RemotePushObserver observer = _changed;
      _observer = observer;
      _remote.addSubscriptionObserver(observer);
    }
    await _phone.requestPermission();
    await _sendSubscription(_remote.subscriptionId);
  }

  void stop() {
    final RemotePushObserver? observer = _observer;
    _observer = null;
    _sent = null;
    if (observer != null) _remote.removeSubscriptionObserver(observer);
  }

  // A failure without network is left for the next sign in to replace
  Future<void> signOut() async {
    stop();
    await _remote.signOut();
  }

  void _changed(String? subscriptionId) =>
      unawaited(_sendSubscription(subscriptionId));

  Future<void> _sendSubscription(String? subscriptionId) async {
    if (_observer == null ||
        subscriptionId == null ||
        !isRegisteredSubscription(subscriptionId) ||
        subscriptionId == _sent) {
      return;
    }
    _sent = subscriptionId;
    final answer = await _subscriptions?.register(
      subscriptionId,
      receives: _remote.receivesPushes,
    );
    if (answer == null) return;
    if (answer.tryGetSuccess() case final bool reminds) {
      await _onServerReminds?.call(reminds);
    } else if (_sent == subscriptionId) {
      _sent = null;
    }
  }
}
