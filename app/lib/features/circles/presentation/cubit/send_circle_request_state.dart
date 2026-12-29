import 'package:app/core/utils/logins.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:equatable/equatable.dart';

class SendCircleRequestState extends Equatable {
  const SendCircleRequestState({
    this.login = '',
    this.mode = CircleAppMode.simplified,
    this.showErrors = false,
    this.status = SendStatus.idle,
    this.errorKey,
    this.sessionEnded = false,
    this.sent,
  });

  final String login;

  final CircleAppMode mode;

  final bool showErrors;

  final SendStatus status;

  final String? errorKey;

  final bool sessionEnded;

  final SentCircleRequest? sent;

  bool get loginValid => Logins.isValid(login);

  @override
  List<Object?> get props => [
    login,
    mode,
    showErrors,
    status,
    errorKey,
    sessionEnded,
    sent,
  ];
}

enum SendStatus { idle, sending, sent }

extension SendCircleRequestCopy on SendCircleRequestState {
  SendCircleRequestState copyWith({
    String? login,
    CircleAppMode? mode,
    bool? showErrors,
    SendStatus? status,
    String? errorKey,
    bool clearError = false,
    bool? sessionEnded,
    SentCircleRequest? sent,
  }) {
    return SendCircleRequestState(
      login: login ?? this.login,
      mode: mode ?? this.mode,
      showErrors: showErrors ?? this.showErrors,
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      sessionEnded: sessionEnded ?? this.sessionEnded,
      sent: sent ?? this.sent,
    );
  }
}
