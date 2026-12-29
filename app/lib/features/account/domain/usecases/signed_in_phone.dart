import 'package:app/core/media/kept_photos.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/push/domain/usecases/push_registration.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';

/// What this phone keeps for the person signed in
class SignedInPhone {
  SignedInPhone(
    this._myCircles,
    this._reminders,
    this._calendar,
    this._push,
    this._photos,
  );

  final MyCirclesUseCase _myCircles;
  final DoseReminders _reminders;
  final CalendarSync _calendar;
  final PushRegistration _push;
  final KeptPhotos _photos;

  List<CareCircleSummary>? _circles;

  Future<void> keep(String accountId, List<CareCircleSummary> circles) async {
    final bool first = _circles == null;
    if (_isKept(circles)) return;
    _circles = circles;
    final List<ReminderCircle> reminded = <ReminderCircle>[
      for (final CareCircleSummary circle in circles)
        ReminderCircle(
          id: circle.id,
          name: circle.name,
          viewerId: accountId,
          viewerIsPatient: circle.isPatient,
          viewerStandsIn: circle.standsInForPatient,
          timeZone: circle.timeZone,
        ),
    ];
    await Future.wait(<Future<void>>[
      _reminders.sync(reminded),
      _calendar.sync(reminded),
      if (first) _push.start(accountId: accountId),
    ]);
  }

  bool _isKept(List<CareCircleSummary> circles) {
    final List<CareCircleSummary>? kept = _circles;
    if (kept == null || kept.length != circles.length) return false;
    for (int i = 0; i < kept.length; i++) {
      if (kept[i] != circles[i]) return false;
    }
    return true;
  }

  Future<void> refresh() =>
      Future.wait(<Future<void>>[_reminders.refresh(), _calendar.refresh()]);

  Future<void> forget() {
    _circles = null;
    _myCircles.forgetNames();
    return Future.wait(<Future<void>>[
      _reminders.clear(),
      _calendar.clear(),
      _push.signOut(),
      _photos.forget(),
    ]);
  }
}
