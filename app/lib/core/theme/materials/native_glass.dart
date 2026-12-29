import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

abstract class NativeGlass {
  NativeGlass._();

  static bool _isSupported = false;

  static bool get isSupported => _isSupported;

  static Future<void> detect() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final IosDeviceInfo ios = await DeviceInfoPlugin().iosInfo;
      final int major = int.tryParse(ios.systemVersion.split('.').first) ?? 0;
      _isSupported = major >= 26;
    } on Exception catch (error) {
      debugPrint('NativeGlass.detect failed: $error');
      _isSupported = false;
    }
  }
}
