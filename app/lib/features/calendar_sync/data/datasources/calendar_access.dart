import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:device_calendar_plus/device_calendar_plus.dart';

/// The permission of the phone's calendar
class CalendarAccess {
  CalendarAccess(this._device);

  final DeviceCalendar _device;

  bool _askedForFull = false;

  /// iOS Add Only is partial: events can be written but not deleted
  Future<AppPermission> read() async {
    try {
      return switch (await _device.hasPermissions()) {
        CalendarPermissionStatus.granted => AppPermission.granted,
        CalendarPermissionStatus.writeOnly => AppPermission.partial,
        CalendarPermissionStatus.notDetermined => AppPermission.notAsked,
        _ => AppPermission.denied,
      };
    } on Exception {
      return AppPermission.denied;
    }
  }

  Future<AppPermission> request() async {
    final AppPermission current = await read();
    if (!current.askable) return current;
    preferFull();
    try {
      await _device.requestPermissions();
    } on Exception {
      return current;
    }
    return read();
  }

  void preferFull() => _device.autoPermissions = AutoPermissionMode.full;

  /// Asks the person once in a run of the app
  Future<bool> isFull() async {
    try {
      CalendarPermissionStatus status = await _device.hasPermissions();
      if (status == CalendarPermissionStatus.granted) return true;
      final bool canAsk =
          status == CalendarPermissionStatus.writeOnly ||
          status == CalendarPermissionStatus.notDetermined;
      if (!canAsk || _askedForFull) return false;
      _askedForFull = true;
      status = await _device.requestPermissions();
      return status == CalendarPermissionStatus.granted;
    } on Exception {
      return false;
    }
  }
}
