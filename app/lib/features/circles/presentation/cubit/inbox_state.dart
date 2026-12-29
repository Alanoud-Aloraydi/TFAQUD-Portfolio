import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:equatable/equatable.dart';

enum InboxStatus { loading, ready, failure }

class InboxState extends Equatable {
  const InboxState({
    this.status = InboxStatus.loading,
    this.inbox = const CircleInbox.empty(),
    this.messageKey,
    this.errorKey,
    this.busyIds = const <String>{},
    this.sessionEnded = false,
  });

  final InboxStatus status;
  final CircleInbox inbox;

  final String? messageKey;

  final String? errorKey;

  final Set<String> busyIds;

  final bool sessionEnded;

  InboxState copyWith({
    InboxStatus? status,
    CircleInbox? inbox,
    String? messageKey,
    String? errorKey,
    bool clearError = false,
    Set<String>? busyIds,
    bool? sessionEnded,
  }) {
    return InboxState(
      status: status ?? this.status,
      inbox: inbox ?? this.inbox,
      messageKey: messageKey ?? this.messageKey,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      busyIds: busyIds ?? this.busyIds,
      sessionEnded: sessionEnded ?? this.sessionEnded,
    );
  }

  @override
  List<Object?> get props => [
    status,
    inbox,
    messageKey,
    errorKey,
    busyIds,
    sessionEnded,
  ];
}
