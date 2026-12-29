import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';

import 'dart:async';

import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:app/features/circles/presentation/cubit/inbox_state.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class InboxCubit extends Cubit<InboxState> {
  InboxCubit(
    this._requests,
    this._myCircles, {
    this.followCircleChanges = false,
  }) : super(const InboxState()) {
    if (followCircleChanges) {
      _changes = _myCircles.changes.listen((_) => load());
    }
  }

  final CircleRequestsUseCase _requests;

  final MyCirclesUseCase _myCircles;

  final bool followCircleChanges;

  StreamSubscription<String?>? _changes;

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  int _revision = 0;

  bool _endedSession(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;

  void _startAnswer(String id) => emit(
    state.copyWith(busyIds: <String>{...state.busyIds, id}, clearError: true),
  );

  Set<String> _withoutBusy(String id) => <String>{...state.busyIds}..remove(id);

  void _refuseAnswer(String id, Failure failure) => emit(
    state.copyWith(
      busyIds: _withoutBusy(id),
      errorKey: failure.messageKey,
      sessionEnded: _endedSession(failure),
    ),
  );

  void errorShown() => emit(state.copyWith(clearError: true));

  Future<void> load() async {
    final int current = ++_revision;
    if (state.status != InboxStatus.ready) {
      emit(state.copyWith(status: InboxStatus.loading));
    }
    final result = await _requests.getInbox();
    if (isClosed || current != _revision) return;
    result.when(
      (CircleInbox inbox) => emit(
        InboxState(
          status: InboxStatus.ready,
          inbox: inbox,
          errorKey: state.errorKey,
          busyIds: state.busyIds,
        ),
      ),
      (Failure failure) {
        if (state.status == InboxStatus.ready) {
          if (_endedSession(failure)) {
            emit(state.copyWith(sessionEnded: true));
          }
          return;
        }
        emit(
          InboxState(
            status: InboxStatus.failure,
            messageKey: failure.messageKey,
            sessionEnded: _endedSession(failure),
          ),
        );
      },
    );
  }

  Future<bool> respondToInvitation(String id, {required bool accept}) async {
    if (state.busyIds.contains(id)) return false;
    _startAnswer(id);
    final result = await _requests.respondToInvitation(id, accept: accept);
    if (isClosed) return false;
    return result.when(
      (String? circleId) {
        final CircleInbox now = state.inbox;
        emit(
          state.copyWith(
            busyIds: _withoutBusy(id),
            inbox: CircleInbox(
              sent: now.sent,
              received: now.received,
              invitations: <ReceivedInvitation>[
                for (final ReceivedInvitation invitation in now.invitations)
                  if (invitation.id != id) invitation,
              ],
              previous: now.previous,
            ),
          ),
        );
        if (circleId != null) _myCircles.notifyCirclesChanged(select: circleId);
        unawaited(load());
        return true;
      },
      (Failure failure) {
        _refuseAnswer(id, failure);
        if (failure is RequestUnavailableFailure) unawaited(load());
        return false;
      },
    );
  }

  Future<bool> cancelRequest(String id) async {
    if (state.busyIds.contains(id)) return false;
    _startAnswer(id);
    final result = await _requests.cancelRequest(id);
    if (isClosed) return false;
    return result.when(
      (_) {
        emit(state.copyWith(busyIds: _withoutBusy(id)));
        unawaited(load());
        return true;
      },
      (Failure failure) {
        _refuseAnswer(id, failure);
        if (failure is RequestUnavailableFailure) unawaited(load());
        return false;
      },
    );
  }
}
