import 'dart:async';

import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef RemindersRead = ({AppPermission? allowed, bool wanted, bool onTime});

class RemindersCubit extends Cubit<RemindersRead> {
  RemindersCubit(this._reminders)
    : super((
        allowed: _reminders.allowed.value,
        wanted: _reminders.enabled.on.value,
        onTime: _reminders.onTime.value,
      )) {
    _changes = <StreamSubscription<Object?>>[
      _reminders.allowed.changes.listen((_) => _read()),
      _reminders.enabled.on.changes.listen((_) => _read()),
      _reminders.onTime.changes.listen((_) => _read()),
    ];
  }

  final DoseReminders _reminders;
  late final List<StreamSubscription<Object?>> _changes;

  void _read() => emit((
    allowed: _reminders.allowed.value,
    wanted: _reminders.enabled.on.value,
    onTime: _reminders.onTime.value,
  ));

  Future<void> refreshPermission() => _reminders.refreshPermission();

  // While the phone has never been asked the tap asks it
  Future<void> ask(AppPermission allowed, {required bool wanted}) async {
    if (allowed.usable) {
      await _reminders.enabled.set(wanted);
    } else {
      await _reminders.requestPermission();
    }
  }

  Future<void> allowOnTime() => _reminders.allowOnTime();

  @override
  Future<void> close() async {
    for (final StreamSubscription<Object?> change in _changes) {
      await change.cancel();
    }
    return super.close();
  }
}
