import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:app/features/circles/presentation/cubit/request_reply_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RequestReplyCubit extends Cubit<RequestReplyState> {
  RequestReplyCubit(this._requests, this.request)
    : super(const RequestReplyState());

  final CircleRequestsUseCase _requests;
  final ReceivedCircleRequest request;

  Future<void> accept() => _answer(accept: true);

  Future<void> decline() => _answer(accept: false);

  Future<void> _answer({required bool accept}) async {
    if (state.sending || state.outcome != ReplyOutcome.none) return;
    emit(state.copyWith(sending: true, clearError: true));
    final result = await _requests.respondToRequest(request.id, accept: accept);
    if (isClosed) return;
    result.when(
      (CircleRequestStatus status) {
        // A canceled request never reaches here since the server refuses it
        final bool agreed = status == CircleRequestStatus.accepted;
        emit(
          state.copyWith(
            sending: false,
            outcome: agreed ? ReplyOutcome.accepted : ReplyOutcome.declined,
          ),
        );
      },
      (Failure failure) => emit(
        state.copyWith(
          sending: false,
          errorKey: failure.messageKey,
          sessionEnded:
              failure is UnauthorizedFailure ||
              failure is SessionExpiredFailure,
        ),
      ),
    );
  }
}
