import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/usecases/medication_plan_changes.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:multiple_result/multiple_result.dart';

enum MedicationsStatus { initial, loading, ready, saving, failure }

class MedicationsState extends Equatable {
  MedicationsState({
    this.status = MedicationsStatus.initial,
    List<MedicationPlan> plans = const [],
    this.messageKey,
  }) : plans = List.unmodifiable(plans);

  final MedicationsStatus status;
  final List<MedicationPlan> plans;
  final String? messageKey;

  MedicationsState copyWith({
    MedicationsStatus? status,
    List<MedicationPlan>? plans,
    String? messageKey,
    bool clearMessage = false,
  }) => MedicationsState(
    status: status ?? this.status,
    plans: plans ?? this.plans,
    messageKey: clearMessage ? null : (messageKey ?? this.messageKey),
  );

  @override
  List<Object?> get props => [status, plans, messageKey];
}

class MedicationsCubit extends Cubit<MedicationsState> {
  MedicationsCubit(this._medications)
    : _planChanges = MedicationPlanChanges(_medications),
      super(MedicationsState()) {
    _changes = _medications.changes.listen(_onChanged);
  }

  final MedicationsUseCase _medications;

  final MedicationPlanChanges _planChanges;

  late final StreamSubscription<String> _changes;

  void _onChanged(String circleId) {
    if (_reads && circleId == _circleId) unawaited(_reread());
  }

  String? _circleId;

  String? _planId;

  bool _reads = false;

  int _revision = 0;

  void bind(String circleId) {
    _circleId = circleId;
  }

  Future<void> load(String circleId, {bool silent = false}) async {
    final bool keep =
        silent &&
        _circleId == circleId &&
        _planId == null &&
        state.status == MedicationsStatus.ready;
    _circleId = circleId;
    _planId = null;
    _reads = true;
    final int current = ++_revision;
    if (!keep) {
      emit(
        state.copyWith(status: MedicationsStatus.loading, clearMessage: true),
      );
    }
    final result = await _medications.getPlans(circleId);
    if (isClosed || current != _revision) return;
    result.when(
      (plans) {
        emit(MedicationsState(status: MedicationsStatus.ready, plans: plans));
      },
      (failure) {
        if (keep) return;
        emit(
          state.copyWith(
            status: MedicationsStatus.failure,
            messageKey: failure.messageKey,
          ),
        );
      },
    );
  }

  Future<void> loadPlan(String circleId, String planId) async {
    _circleId = circleId;
    _planId = planId;
    _reads = true;
    final int current = ++_revision;
    emit(state.copyWith(status: MedicationsStatus.loading, clearMessage: true));
    final result = await _medications.getPlan(circleId, planId);
    if (isClosed || current != _revision) return;
    result.when(
      (plan) => emit(
        MedicationsState(status: MedicationsStatus.ready, plans: [plan]),
      ),
      (failure) => emit(
        MedicationsState(
          status: MedicationsStatus.failure,
          messageKey: failure.messageKey,
        ),
      ),
    );
  }

  Future<void> _reread() async {
    final String circleId = _circleId!;
    final String? planId = _planId;
    if (state.status == MedicationsStatus.saving) return;
    final int current = ++_revision;
    final result = await _planChanges.read(circleId, planId);
    if (isClosed ||
        current != _revision ||
        state.status == MedicationsStatus.saving) {
      return;
    }
    result.when(
      (plans) =>
          emit(MedicationsState(status: MedicationsStatus.ready, plans: plans)),
      (failure) {
        if (state.status == MedicationsStatus.loading) {
          emit(
            state.copyWith(
              status: MedicationsStatus.failure,
              messageKey: failure.messageKey,
            ),
          );
        }
      },
    );
  }

  Future<bool> create(MedicationPlanDraft draft) async {
    final circleId = _circleId;
    if (circleId == null || state.status == MedicationsStatus.saving) {
      return false;
    }
    emit(state.copyWith(status: MedicationsStatus.saving, clearMessage: true));
    // A reading already on its way has the list from before this change
    _revision++;
    final result = await _medications.createPlan(circleId, draft);
    if (isClosed) return false;
    return result.when(
      (plan) {
        emit(
          MedicationsState(
            status: MedicationsStatus.ready,
            plans: [...state.plans, plan],
          ),
        );
        return true;
      },
      (failure) {
        emit(
          state.copyWith(
            status: MedicationsStatus.ready,
            messageKey: failure.messageKey,
          ),
        );
        return false;
      },
    );
  }

  bool _replacePlan(Result<MedicationPlan, Failure> result) {
    if (isClosed) return false;
    return result.when(
      (MedicationPlan changed) {
        emit(
          MedicationsState(
            status: MedicationsStatus.ready,
            plans: _planChanges.replace(state.plans, changed),
          ),
        );
        return true;
      },
      (failure) {
        emit(
          state.copyWith(
            status: MedicationsStatus.ready,
            messageKey: failure.messageKey,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> revise(MedicationPlan plan, MedicationPlanDraft draft) async {
    final circleId = _circleId;
    if (circleId == null || state.status == MedicationsStatus.saving) {
      return false;
    }
    emit(state.copyWith(status: MedicationsStatus.saving, clearMessage: true));
    // A reading already on its way has the list from before this change
    _revision++;
    return _replacePlan(await _planChanges.revise(circleId, plan, draft));
  }

  Future<bool> discontinue(MedicationPlan plan) async {
    final circleId = _circleId;
    if (circleId == null || state.status == MedicationsStatus.saving) {
      return false;
    }
    emit(state.copyWith(status: MedicationsStatus.saving, clearMessage: true));
    // A reading already on its way has the list from before this change
    _revision++;
    final result = await _medications.discontinuePlan(circleId, plan.id);
    return _replacePlan(result);
  }

  Future<bool> cancelPending(MedicationPlan plan) async {
    final circleId = _circleId;
    if (circleId == null ||
        plan.pendingVersion == null ||
        state.status == MedicationsStatus.saving) {
      return false;
    }
    emit(state.copyWith(status: MedicationsStatus.saving, clearMessage: true));
    // A reading already on its way has the list from before this change
    _revision++;
    return _replacePlan(await _planChanges.cancelPending(circleId, plan)!);
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
