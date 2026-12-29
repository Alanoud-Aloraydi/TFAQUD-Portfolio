import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/errors/network_failures.dart';

import 'dart:async';

import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_outcome.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_loading.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppointmentsCubit extends Cubit<AppointmentsState> {
  AppointmentsCubit(this._repository) : super(const AppointmentsState()) {
    _changes = _repository.changes.listen((circleId) {
      if (circleId == _openCircleId) unawaited(load(circleId, silent: true));
    });
  }

  final AppointmentsUseCase _repository;
  late final StreamSubscription<String> _changes;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  String? _openCircleId;

  /// Goes up at each load so an older reading that ends later is dropped
  int _revision = 0;

  bool _writing = false;

  Future<void> load(String circleId, {bool silent = false}) async {
    if (isClosed) return;
    final changed = _openCircleId != circleId;
    _openCircleId = circleId;
    final current = ++_revision;
    final bool keep =
        silent && !changed && state.status == AppointmentsLoadStatus.ready;
    if (!keep) {
      emit(
        AppointmentsState(
          status: AppointmentsLoadStatus.loading,
          appointments: changed ? const [] : state.appointments,
        ),
      );
    }
    final result = await _repository.appointments(circleId);
    if (isClosed || current != _revision) return;
    emit(
      result.when(
        (appointments) => AppointmentsState(
          status: AppointmentsLoadStatus.ready,
          appointments: appointments,
        ),
        (Failure failure) => AppointmentsState(
          status: keep
              ? AppointmentsLoadStatus.ready
              : AppointmentsLoadStatus.failure,
          appointments: state.appointments,
          errorKey: keep ? null : failure.messageKey,
        ),
      ),
    );
  }

  Future<String?> create(String circleId, AppointmentDraft draft) =>
      _write(circleId, () => _repository.create(circleId, draft));

  Future<String?> revise(
    String circleId,
    CareAppointment appointment,
    AppointmentDraft draft,
  ) => _write(circleId, () => _repository.revise(circleId, appointment, draft));

  Future<String?> setStatus(
    String circleId,
    CareAppointment appointment,
    AppointmentStatus status,
  ) => _write(
    circleId,
    () => _repository.setStatus(circleId, appointment, status),
  );

  Future<String?> changeOutcome(
    String circleId,
    CareAppointment appointment,
    AppointmentOutcome outcome,
  ) => _write(
    circleId,
    () => _repository.changeOutcome(circleId, appointment, outcome),
  );

  Future<String?> _write(
    String circleId,
    Future<Result<CareAppointment, Failure>> Function() operation,
  ) async {
    if (_writing) return 'error.unknown';
    _writing = true;
    final Failure? failure = (await operation()).tryGetError();
    _writing = false;
    if (!isClosed &&
        _openCircleId == circleId &&
        (failure is ConflictFailure || failure is NotFoundFailure)) {
      unawaited(load(circleId));
    }
    return failure?.messageKey;
  }
}
