import 'dart:async';

import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class NotificationTap {}

class TapToOpen extends NotificationTap {
  TapToOpen(this.payload);

  final String payload;
}

class TapSnoozed extends NotificationTap {}

class NotificationTapsCubit extends Cubit<NotificationTap?> {
  NotificationTapsCubit(this._reminders) : super(null) {
    final String? launch = _reminders.takeLaunchTap();
    if (launch != null) _take(launch);
    _taps = _reminders.taps.listen(_take);
  }

  final DoseReminders _reminders;
  late final StreamSubscription<String> _taps;

  bool _ready = false;
  String? _waiting;

  // A tap waits until the page has read what it opens
  void setReady(bool ready) {
    _ready = ready;
    _openWaiting();
  }

  void _take(String payload) {
    if (isSnoozeTap(payload)) {
      unawaited(_snooze(payload));
      return;
    }
    _waiting = payload;
    _openWaiting();
  }

  void _openWaiting() {
    final String? payload = _waiting;
    if (!_ready || payload == null) return;
    _waiting = null;
    emit(TapToOpen(payload));
  }

  Future<void> _snooze(String payload) async {
    final bool done = await _reminders.snoozeTap(payload);
    if (done && !isClosed) emit(TapSnoozed());
  }

  @override
  Future<void> close() async {
    await _taps.cancel();
    return super.close();
  }
}
