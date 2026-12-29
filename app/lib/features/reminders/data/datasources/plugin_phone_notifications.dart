import 'package:app/core/utils/phone_platform.dart';
import 'package:app/features/reminders/data/datasources/notification_sound.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';

import 'dart:async';

import 'package:app/features/reminders/data/datasources/tap_inbox.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/core/localization/service_texts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class PluginPhoneNotifications implements PhoneNotifications {
  PluginPhoneNotifications({this._pushTaps = const Stream<String>.empty()});

  final Stream<String> _pushTaps;
  final _plugin = FlutterLocalNotificationsPlugin();
  final TapInbox _inbox = TapInbox();
  final NativeReminderTaps _nativeTaps = const NativeReminderTaps();
  bool _ready = false;

  @override
  Future<void> initialize() async {
    if (!runsOnPhone) return;
    await _plugin.initialize(
      settings: notificationInitializationSettings(),
      onDidReceiveNotificationResponse: (NotificationResponse response) =>
          _inbox.deliverResponse(response.payload, response.actionId),
    );
    await listenForNotificationTaps(_plugin, _nativeTaps, _inbox);
    await _plugin.android?.createNotificationChannel(reminderChannel);
    listenToPushTaps();
    _ready = true;
    // Android plays the channel's sound
    if (runsOnIOS) unawaited(installNotificationSound());
  }

  @visibleForTesting
  void listenToPushTaps() => _pushTaps.listen((String kind) {
    if (kind.isEmpty) return;
    deliverTap(pushTap(kind));
  });

  @visibleForTesting
  void deliverTap(String tap) => _inbox.deliver(tap);

  @override
  Future<AppPermission> permission() async =>
      _ready ? readNotificationPermission(_plugin) : AppPermission.notAsked;

  @override
  Future<bool> requestPermission() async =>
      _ready && await askNotificationPermission(_plugin);

  @override
  Future<bool> comesOnTime() async => !_ready || await _exactAllowed(_plugin);

  @override
  Future<void> allowOnTime() async {
    if (_ready) await _plugin.android?.requestExactAlarmsPermission();
  }

  @override
  Future<Map<int, String>> pending() async {
    if (!_ready) return const <int, String>{};
    return pendingNotificationPayloads(_plugin);
  }

  @override
  Future<void> schedule(ScheduledNotification notification) async {
    if (_ready) await scheduleNotification(_plugin, notification);
  }

  @override
  Future<void> cancel(int id) async {
    if (_ready) await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    if (_ready) await _plugin.cancelAll();
  }

  @override
  Stream<String> get taps => _inbox.taps;

  @override
  String? takeLaunchTap() => _inbox.takeLaunchTap();
}

InitializationSettings notificationInitializationSettings() =>
    InitializationSettings(
      android: const AndroidInitializationSettings(
        '@drawable/ic_stat_onesignal_default',
      ),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: <DarwinNotificationCategory>[
          DarwinNotificationCategory(
            reminderCategory,
            actions: <DarwinNotificationAction>[
              DarwinNotificationAction.plain(
                snoozeAction,
                ServiceTexts.snoozeAction,
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.foreground,
                },
              ),
            ],
          ),
        ],
      ),
    );

Future<AppPermission> readNotificationPermission(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final AndroidFlutterLocalNotificationsPlugin? android = plugin.android;
  if (android != null) {
    final bool? enabled = await android.areNotificationsEnabled();
    return enabled == true ? AppPermission.granted : AppPermission.denied;
  }
  final NotificationsEnabledOptions? options = await plugin.ios
      ?.checkPermissions();
  if (options == null) return AppPermission.notAsked;
  if (options.isEnabled) return AppPermission.granted;
  // iOS «Deliver Quietly»: allowed but with no alert and no sound
  if (options.isProvisionalEnabled) return AppPermission.partial;
  return AppPermission.denied;
}

Future<bool> askNotificationPermission(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final AndroidFlutterLocalNotificationsPlugin? android = plugin.android;
  if (android != null) {
    return await android.requestNotificationsPermission() ?? false;
  }
  return await plugin.ios?.requestPermissions(alert: true, sound: true) ??
      false;
}

Future<Map<int, String>> pendingNotificationPayloads(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final List<PendingNotificationRequest> requests = await plugin
      .pendingNotificationRequests();
  return <int, String>{
    for (final PendingNotificationRequest request in requests)
      request.id: request.payload ?? '',
  };
}

Future<void> scheduleNotification(
  FlutterLocalNotificationsPlugin plugin,
  ScheduledNotification notification,
) async => plugin.zonedSchedule(
  id: notification.id,
  title: notification.title,
  body: notification.body,
  scheduledDate: tz.TZDateTime.from(notification.at.toUtc(), tz.UTC),
  notificationDetails: notificationDetailsOf(notification),
  androidScheduleMode: await _exactAllowed(plugin)
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle,
  payload: notification.payload,
);

// Only Android can refuse the exact minute
Future<bool> _exactAllowed(FlutterLocalNotificationsPlugin plugin) async =>
    await plugin.android?.canScheduleExactNotifications() ?? true;

NotificationDetails notificationDetailsOf(ScheduledNotification notification) =>
    NotificationDetails(
      iOS: DarwinNotificationDetails(
        threadIdentifier: notification.thread,
        presentSound: true,
        sound: notificationSound,
        categoryIdentifier: notification.snoozable ? reminderCategory : null,
        interruptionLevel: notification.thread != null
            ? InterruptionLevel.timeSensitive
            : InterruptionLevel.active,
      ),
      android: AndroidNotificationDetails(
        reminderChannel.id,
        reminderChannel.name,
        channelDescription: reminderChannel.description,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        groupKey: notification.thread,
        actions: notification.snoozable
            ? const <AndroidNotificationAction>[
                AndroidNotificationAction(
                  snoozeAction,
                  ServiceTexts.snoozeAction,
                  showsUserInterface: true,
                ),
              ]
            : null,
      ),
    );

Future<void> listenForNotificationTaps(
  FlutterLocalNotificationsPlugin plugin,
  NativeReminderTaps nativeTaps,
  TapInbox inbox,
) async {
  if (runsOnIOS) {
    await nativeTaps.listen(inbox.deliverResponse);
    return;
  }
  final NotificationAppLaunchDetails? launch = await plugin
      .getNotificationAppLaunchDetails();
  final NotificationResponse? response = launch?.notificationResponse;
  if ((launch?.didNotificationLaunchApp ?? false) && response != null) {
    inbox.deliverResponse(response.payload, response.actionId);
  }
}

class NativeReminderTaps {
  const NativeReminderTaps([
    this._channel = const MethodChannel('tafaqod/reminder_taps'),
  ]);

  final MethodChannel _channel;

  Future<void> listen(
    void Function(String payload, String action) onTap,
  ) async {
    void give(Object? tap) {
      if (tap case {
        'payload': final String payload,
        'action': final String action,
      }) {
        onTap(payload, action);
      }
    }

    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'tap') give(call.arguments);
    });
    try {
      final List<Object?> kept =
          await _channel.invokeListMethod<Object?>('listen') ?? <Object?>[];
      kept.forEach(give);
    } on MissingPluginException {
      // No plugin on this platform
    }
  }
}

const String reminderCategory = 'tafaqod.reminder';

const AndroidNotificationChannel reminderChannel = AndroidNotificationChannel(
  'tafaqod.reminders',
  ServiceTexts.channelName,
  description: ServiceTexts.channelDescription,
  importance: Importance.high,
);
