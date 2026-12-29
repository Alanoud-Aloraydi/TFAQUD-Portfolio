import 'package:app/features/reminders/domain/entities/notification_taps.dart';

import 'dart:async';

class TapInbox {
  final StreamController<String> _taps = StreamController<String>.broadcast();
  String? _launchTap;

  Stream<String> get taps => _taps.stream;

  void deliver(String tap) {
    if (_taps.hasListener) {
      _taps.add(tap);
    } else {
      _launchTap = tap;
    }
  }

  void deliverResponse(String? payload, String? action) {
    if (payload == null || payload.isEmpty) return;
    deliver(action == snoozeAction ? '$snoozeTapPrefix$payload' : payload);
  }

  String? takeLaunchTap() {
    final String? tap = _launchTap;
    _launchTap = null;
    return tap;
  }
}
