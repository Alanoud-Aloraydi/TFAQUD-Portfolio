import 'package:app/core/utils/phone_platform.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

// iOS allows no deeper link than the app's page
Future<bool> openAppSettingsPage() => appSettingsOpener();

@visibleForTesting
Future<bool> Function() appSettingsOpener = _launchSettings;

Future<bool> _launchSettings() async {
  try {
    if (runsOnIOS) return await launchUrl(Uri.parse('app-settings:'));
    // Android has no link to this page and the calendar plugin opens it
    await DeviceCalendar.instance.openAppSettings();
    return true;
  } on Exception catch (error) {
    debugPrint('The Settings page did not open: $error');
    return false;
  }
}
