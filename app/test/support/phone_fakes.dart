import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/core/media/kept_photos.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/features/push/domain/repositories/push_subscriptions.dart';
import 'package:app/core/utils/watched.dart';

import 'dart:async';

import 'package:app/core/storage/shared_preferences_store.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/reminders/domain/usecases/reminders_enabled.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePhoneNotifications implements PhoneNotifications {
  final Map<int, ScheduledNotification> scheduled =
      <int, ScheduledNotification>{};
  final StreamController<String> tapController =
      StreamController<String>.broadcast();

  int permissionRequests = 0;
  int cancelAlls = 0;
  String? launchTap;

  List<ScheduledNotification> get inOrder => scheduled.values.toList()
    ..sort(
      (ScheduledNotification a, ScheduledNotification b) =>
          a.at.compareTo(b.at),
    );

  @override
  Future<void> initialize() async {}

  AppPermission allowed = AppPermission.granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<AppPermission> permission() async => allowed;

  bool onTime = true;
  int onTimeRequests = 0;

  @override
  Future<bool> comesOnTime() async => onTime;

  @override
  Future<void> allowOnTime() async {
    onTimeRequests++;
    onTime = true;
  }

  @override
  Future<Map<int, String>> pending() async => <int, String>{
    for (final MapEntry<int, ScheduledNotification> entry in scheduled.entries)
      entry.key: entry.value.payload,
  };

  @override
  Future<void> schedule(ScheduledNotification notification) async {
    scheduled[notification.id] = notification;
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAlls++;
    scheduled.clear();
  }

  @override
  Stream<String> get taps => tapController.stream;

  @override
  String? takeLaunchTap() {
    final String? tap = launchTap;
    launchTap = null;
    return tap;
  }
}

class FakeDoseReminders extends Fake implements DoseReminders {
  FakeDoseReminders([FakePhoneNotifications? phone])
    : phone = phone ?? FakePhoneNotifications();

  final FakePhoneNotifications phone;
  bool result = true;

  @override
  Stream<String> get taps => phone.taps;

  @override
  String? takeLaunchTap() => phone.takeLaunchTap();

  @override
  final WatchedValue<AppPermission?> allowed = WatchedValue<AppPermission?>(
    null,
  );

  @override
  final RemindersEnabled enabled = RemindersEnabled(
    const SharedPreferencesStore(),
  );

  @override
  final WatchedValue<Map<String, TaskSnooze>> snoozes =
      WatchedValue<Map<String, TaskSnooze>>(const <String, TaskSnooze>{});

  @override
  Future<AppPermission> refreshPermission() async =>
      allowed.value ?? phone.allowed;

  bool remindLater = true;
  final List<String> snoozed = <String>[];
  final List<List<ReminderCircle>> synced = <List<ReminderCircle>>[];
  int refreshes = 0;
  int clears = 0;

  @override
  Future<void> sync(List<ReminderCircle> circles) async {
    synced.add(circles);
  }

  @override
  Future<void> refresh() async {
    refreshes++;
  }

  @override
  Future<void> clear() async => clears++;

  @override
  Future<bool> canRemindLater() async => remindLater;

  @override
  final WatchedValue<bool> onTime = WatchedValue<bool>(true);
  bool offered = false;

  @override
  Future<bool> offerOnTime() async => offered;

  @override
  Future<void> allowOnTime() => phone.allowOnTime();

  @override
  Future<bool> snoozeTap(String tap) async {
    snoozed.add(tap);
    return result;
  }
}

class FakeCalendarSync extends Fake implements CalendarSync {
  FakeCalendarSync([Set<String>? on, this.access = AppPermission.granted])
    : on = on ?? <String>{};

  final Set<String> on;
  final List<List<ReminderCircle>> synced = <List<ReminderCircle>>[];
  int refreshes = 0;
  int clears = 0;

  AppPermission access;

  AppPermission? grantOnRequest;

  int requests = 0;

  @override
  Future<AppPermission> permission() async => access;

  @override
  Future<AppPermission> requestPermission() async {
    requests++;
    return access = grantOnRequest ?? access;
  }

  @override
  Future<bool> isEnabled(
    String circleId,
    CalendarSyncCategory category,
  ) async => on.contains('$circleId:${category.name}');

  @override
  Future<void> setEnabled(
    String circleId,
    CalendarSyncCategory category,
    bool value,
  ) async {
    final String key = '$circleId:${category.name}';
    if (value) {
      on.add(key);
    } else {
      on.remove(key);
    }
  }

  @override
  Future<bool> isCircleEnabled(String circleId) async =>
      CalendarSyncCategory.values.any(
        (CalendarSyncCategory category) =>
            on.contains('$circleId:${category.name}'),
      );

  @override
  Future<void> setCircleEnabled(String circleId, bool value) async {
    for (final CalendarSyncCategory category in CalendarSyncCategory.values) {
      await setEnabled(circleId, category, value);
    }
  }

  @override
  Future<void> sync(List<ReminderCircle> circles) async {
    synced.add(circles);
  }

  @override
  Future<void> refresh() async {
    refreshes++;
  }

  @override
  Future<void> clear() async => clears++;
}

class FakeRemotePush implements RemotePush {
  final StreamController<String> tapController =
      StreamController<String>.broadcast();
  final List<String> signIns = <String>[];
  final List<RemotePushObserver> observers = <RemotePushObserver>[];
  int signOuts = 0;
  int permissionRequests = 0;
  String? id;

  void register(String subscriptionId) {
    id = subscriptionId;
    for (final RemotePushObserver observer in List.of(observers)) {
      observer(subscriptionId);
    }
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<Result<void, Failure>> signIn(String accountId) async {
    signIns.add(accountId);
    return const Success(null);
  }

  @override
  Future<Result<void, Failure>> signOut() async {
    signOuts++;
    return const Success(null);
  }

  @override
  String? get subscriptionId => id;

  @override
  bool receivesPushes = true;

  @override
  void addSubscriptionObserver(RemotePushObserver observer) =>
      observers.add(observer);

  @override
  void removeSubscriptionObserver(RemotePushObserver observer) =>
      observers.remove(observer);

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  final List<bool> wanted = <bool>[];

  @override
  Future<void> setWanted(bool wanted) async => this.wanted.add(wanted);

  @override
  Stream<String> get taps => tapController.stream;
}

class FakePushSubscriptions implements PushSubscriptions {
  final List<String> sent = <String>[];
  int tries = 0;
  int failures = 0;

  @override
  Future<Result<bool, Failure>> register(
    String subscriptionId, {
    required bool receives,
  }) async {
    if (++tries <= failures) return const Error(NetworkFailure());
    sent.add(subscriptionId);
    return const Success(false);
  }
}

class FakeSignedInPhone extends Fake implements SignedInPhone {
  final List<List<CareCircleSummary>> kept = <List<CareCircleSummary>>[];
  int refreshes = 0;

  @override
  Future<void> keep(String accountId, List<CareCircleSummary> circles) async =>
      kept.add(circles);

  @override
  Future<void> refresh() async => refreshes++;
}

class FakePhotoCache implements PhotoCache, KeptPhotos {
  int invalidations = 0;

  @override
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  @override
  void invalidateCache() => invalidations++;

  int forgotten = 0;

  @override
  Future<void> forget() async => forgotten++;
}
