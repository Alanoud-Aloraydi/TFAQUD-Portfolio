import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/push/data/models/push_tap_model.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:flutter/foundation.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

const String oneSignalAppId = '50e5581f-1938-47b7-a23a-c65c70c4a26d';

// On web and desktop OneSignal has no SDK so every call does nothing
class OneSignalRemotePush with RepositoryGuard implements RemotePush {
  final Map<RemotePushObserver, OnPushSubscriptionChangeObserver> _observers =
      <RemotePushObserver, OnPushSubscriptionChangeObserver>{};
  final StreamController<String> _taps = StreamController<String>.broadcast();
  bool _started = false;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<void> initialize() async {
    if (_started || !_supported) return;
    _started = true;
    await OneSignal.Debug.setLogLevel(
      kDebugMode ? OSLogLevel.verbose : OSLogLevel.error,
    );
    await OneSignal.initialize(oneSignalAppId);
    OneSignal.Notifications.addClickListener((OSNotificationClickEvent tap) {
      final Map<String, dynamic>? data = tap.notification.additionalData;
      final String? text = pushTapText(data, action: tap.result.actionId);
      if (text != null) _taps.add(text);
    });
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<Result<void, Failure>> signIn(String accountId) => guard(() async {
    if (_started) await OneSignal.login(accountId);
  });

  @override
  Future<Result<void, Failure>> signOut() => guard(() async {
    if (_started) await OneSignal.logout();
  });

  @override
  String? get subscriptionId =>
      _started ? OneSignal.User.pushSubscription.id : null;

  @override
  bool get receivesPushes =>
      _started && (OneSignal.User.pushSubscription.optedIn ?? false);

  @override
  void addSubscriptionObserver(RemotePushObserver observer) {
    if (!_started || _observers.containsKey(observer)) return;
    void changed(OSPushSubscriptionChangedState state) =>
        observer(state.current.id);
    _observers[observer] = changed;
    OneSignal.User.pushSubscription.addObserver(changed);
  }

  @override
  void removeSubscriptionObserver(RemotePushObserver observer) {
    if (_observers.remove(observer) case final changed?) {
      OneSignal.User.pushSubscription.removeObserver(changed);
    }
  }

  @override
  Future<bool> requestPermission() async =>
      _started && await OneSignal.Notifications.requestPermission(true);

  @override
  Future<void> setWanted(bool wanted) async {
    if (!_started) return;
    final push = OneSignal.User.pushSubscription;
    if (!wanted) return push.optOut();
    // optIn would ask for a permission the phone lacks
    if (OneSignal.Notifications.permission) await push.optIn();
  }
}
