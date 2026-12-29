import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// MediaQuery does not expose iOS Reduce Transparency
abstract class AppAccessibility {
  static const channel = MethodChannel('tafaqod/accessibility');

  static final reduceTransparency = ValueNotifier<bool>(false);

  static Future<void> initialize() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final AndroidDeviceInfo android = await DeviceInfoPlugin().androidInfo;
        reduceTransparency.value = blurIsCostly(android.version.sdkInt);
      } on Exception catch (error) {
        debugPrint('AppAccessibility.initialize failed: $error');
      }
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    channel.setMethodCallHandler((call) async {
      if (call.method == 'reduceTransparencyChanged' &&
          call.arguments is bool) {
        reduceTransparency.value = call.arguments as bool;
      }
    });
    reduceTransparency.value =
        await channel.invokeMethod<bool>('reduceTransparency') ?? false;
  }

  /// Below Android 10 the blur under every bar redraws slowly enough to stutter
  @visibleForTesting
  static bool blurIsCostly(int sdkInt) => sdkInt < 29;
}
