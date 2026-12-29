import 'dart:async';

import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SnoozesCubit extends Cubit<Map<String, TaskSnooze>> {
  SnoozesCubit(this._snoozer) : super(_snoozer.snoozes.value) {
    _changes = _snoozer.snoozes.changes.listen(emit);
  }

  final TaskSnoozer _snoozer;
  late final StreamSubscription<Map<String, TaskSnooze>> _changes;

  Future<bool> canRemindLater() => _snoozer.canRemindLater();

  Future<bool> offerOnTime() => _snoozer.offerOnTime();

  Future<void> allowOnTime() => _snoozer.allowOnTime();

  Future<bool> snooze(SnoozableTask task, Duration after) =>
      _snoozer.snooze(task, after);

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
