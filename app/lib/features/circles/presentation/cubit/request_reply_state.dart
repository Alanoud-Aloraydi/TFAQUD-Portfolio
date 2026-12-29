import 'package:equatable/equatable.dart';

enum ReplyOutcome { none, accepted, declined }

class RequestReplyState extends Equatable {
  const RequestReplyState({
    this.sending = false,
    this.outcome = ReplyOutcome.none,
    this.errorKey,
    this.sessionEnded = false,
  });

  final bool sending;
  final ReplyOutcome outcome;

  final String? errorKey;
  final bool sessionEnded;

  RequestReplyState copyWith({
    bool? sending,
    ReplyOutcome? outcome,
    String? errorKey,
    bool clearError = false,
    bool? sessionEnded,
  }) {
    return RequestReplyState(
      sending: sending ?? this.sending,
      outcome: outcome ?? this.outcome,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      sessionEnded: sessionEnded ?? this.sessionEnded,
    );
  }

  @override
  List<Object?> get props => [sending, outcome, errorKey, sessionEnded];
}
