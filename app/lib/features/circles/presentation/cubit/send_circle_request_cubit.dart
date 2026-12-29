import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/utils/logins.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/presentation/cubit/send_circle_request_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SendCircleRequestCubit extends Cubit<SendCircleRequestState> {
  SendCircleRequestCubit(this._requests)
    : super(const SendCircleRequestState());

  final CircleRequestsUseCase _requests;

  void loginChanged(String typed) {
    emit(state.copyWith(login: Logins.clean(typed), clearError: true));
  }

  void chooseMode(CircleAppMode mode) {
    emit(state.copyWith(mode: mode, clearError: true));
  }

  Future<bool> send() async {
    if (state.status != SendStatus.idle) return false;
    if (!state.loginValid) {
      emit(state.copyWith(showErrors: true, clearError: true));
      return false;
    }
    emit(
      state.copyWith(
        status: SendStatus.sending,
        showErrors: false,
        clearError: true,
      ),
    );
    final result = await _requests.sendCircleRequest(
      NewCircleRequest(addressee: state.login, proposedAppMode: state.mode),
    );
    if (isClosed) return false;
    return result.when(
      (SentCircleRequest sent) {
        emit(state.copyWith(status: SendStatus.sent, sent: sent));
        return true;
      },
      (Failure failure) {
        emit(
          state.copyWith(
            status: SendStatus.idle,
            errorKey: failure.messageKey,
            sessionEnded: _ended(failure),
          ),
        );
        return false;
      },
    );
  }

  bool _ended(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;
}
