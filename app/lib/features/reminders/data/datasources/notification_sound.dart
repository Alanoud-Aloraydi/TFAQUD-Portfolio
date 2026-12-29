import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';

const String notificationSound = 'tafaqod_chime.wav';

const String notificationSoundAsset = 'assets/sounds/$notificationSound';

// Copies notificationSound to `Library/Sounds` where iOS finds it for the reminders
Future<void> installNotificationSound() async {
  try {
    final Directory library = await getLibraryDirectory();
    final File file = File('${library.path}/Sounds/$notificationSound');
    final data = await rootBundle.load(notificationSoundAsset);
    if (file.existsSync() && file.lengthSync() == data.lengthInBytes) {
      return;
    }
    await file.parent.create(recursive: true);
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
  } on Exception catch (error) {
    debugPrint('The notification sound was not copied: $error');
  }
}

extension NotificationPlatforms on FlutterLocalNotificationsPlugin {
  IOSFlutterLocalNotificationsPlugin? get ios =>
      resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  AndroidFlutterLocalNotificationsPlugin? get android =>
      resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
}
