import 'package:app/core/media/photo_repository.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';

import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_mode_use_case.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:multiple_result/multiple_result.dart';

class SimplifiedModeCubit extends Cubit<SimplifiedModeState> {
  SimplifiedModeCubit(
    this._useCase, {
    required this._phone,
    required this._photos,
    required this._shownClock,
    DateTime Function()? clock,
    Duration tick = const Duration(minutes: 1),
  }) : clock = clock ?? DateTime.now,
       super(SimplifiedModeState(now: (clock ?? DateTime.now)())) {
    _ticker = Timer.periodic(tick, (_) => _followClock());
    _photos.changes.addListener(_onPhotoChanged);
    _snoozes = _useCase.snoozes.changes.listen((_) => _followSnoozes());
    _followSnoozes();
  }

  final SimplifiedModeUseCase _useCase;
  final DateTime Function() clock;
  final SignedInPhone _phone;
  final PhotoCache _photos;
  final ShownCircleClock _shownClock;
  late final Timer _ticker;
  late final StreamSubscription<Map<String, TaskSnooze>> _snoozes;

  void _onPhotoChanged() => unawaited(load());

  void messageShown() => emit(state.copyWith(clearMessage: true));

  @override
  Future<void> close() {
    _ticker.cancel();
    _photos.changes.removeListener(_onPhotoChanged);
    unawaited(_snoozes.cancel());
    return super.close();
  }

  void _followClock() {
    if (isClosed) return;
    emit(state.copyWith(now: clock()));
  }

  void _followSnoozes() {
    if (isClosed) return;
    emit(state.copyWith(snoozes: _useCase.snoozes.value));
  }

  int _revision = 0;

  Future<void> load() async {
    final int revision = ++_revision;
    if (state.day == null) {
      emit(state.copyWith(status: SimplifiedModeStatus.loading));
    }
    final Result<SimplifiedDay, Failure> result = await _useCase.loadDay(
      clock(),
    );
    if (isClosed || revision != _revision) return;
    result.when(
      (SimplifiedDay day) {
        _shownClock.show(day.timeZone);
        emit(
          state.copyWith(
            status: SimplifiedModeStatus.ready,
            day: day,
            now: clock(),
            clearMessage: true,
          ),
        );
        unawaited(_phone.keep(day.accountId, <CareCircleSummary>[day.circle]));
      },
      (Failure failure) => emit(
        state.copyWith(
          status: state.day == null
              ? SimplifiedModeStatus.failure
              : SimplifiedModeStatus.ready,
          messageKey: failure.messageKey,
        ),
      ),
    );
  }

  Future<void> resumed() async {
    _photos.invalidateCache();
    await (load(), _phone.refresh()).wait;
  }

  Future<DateTime?> takeDose(DoseOccurrence dose) async {
    final DateTime takenAt = clock();
    final bool saved = await _write(
      (day) => _useCase.takeDose(day.circleId, dose, takenAt),
    );
    return saved ? takenAt : null;
  }

  Future<bool> skipDose(
    DoseOccurrence dose,
    DoseSkipReason? reason, {
    String? note,
  }) => _write(
    (day) => _useCase.skipDose(day.circleId, dose, reason, note: note),
  );

  Future<bool> attendAppointment(CareAppointment visit) =>
      _write((day) => _useCase.attendAppointment(day.circleId, visit));

  Future<bool> _write<T extends Object>(
    Future<Result<T, Failure>> Function(SimplifiedDay day) write,
  ) async {
    final SimplifiedDay? day = state.day;
    if (day == null || state.saving) return false;
    emit(state.copyWith(saving: true, clearMessage: true));
    final Result<T, Failure> result = await write(day);
    if (isClosed) return false;
    final Failure? failure = result.tryGetError();
    emit(state.copyWith(saving: false, messageKey: failure?.messageKey));
    unawaited(load());
    return failure == null;
  }

  Future<void> snooze({
    required TodayTask task,
    required Duration after,
  }) async {
    final SimplifiedDay? day = state.day;
    if (day == null || state.saving) return;
    emit(state.copyWith(saving: true));
    try {
      await _useCase.snooze(day.circleId, task, after);
    } finally {
      if (!isClosed) emit(state.copyWith(saving: false));
    }
  }
}
