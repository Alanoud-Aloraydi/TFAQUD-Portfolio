import 'package:app/core/utils/time_zones.dart';
import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

abstract interface class DeviceZone {
  Future<String> current();
}

class PluginDeviceZone implements DeviceZone {
  @override
  Future<String> current() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } on PlatformException {
      return defaultPatientZone;
    } on MissingPluginException {
      // The web and tests have no plugin
      return defaultPatientZone;
    }
  }
}
