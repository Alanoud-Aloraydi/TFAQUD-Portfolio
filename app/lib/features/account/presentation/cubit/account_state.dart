import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:equatable/equatable.dart';

class AccountState extends Equatable {
  const AccountState({
    this.status = AccountStatus.loading,
    this.account,
    this.circles = const <CareCircleSummary>[],
    this.sent = const <SentCircleRequest>[],
    this.messageKey,
    this.errorKey,
    this.noticeKey,
    this.busyIds = const <String>{},
    this.deleting = false,
    this.deletePrompt = DeletePrompt.none,
    this.deletion = const AccountDeletion(),
    this.signedOut = false,
    this.sessionEnded = false,
  });

  final AccountStatus status;
  final AccountSummary? account;

  final List<CareCircleSummary> circles;

  final List<SentCircleRequest> sent;

  final String? messageKey;

  final String? errorKey;

  final String? noticeKey;

  final Set<String> busyIds;

  final bool deleting;
  final DeletePrompt deletePrompt;

  final AccountDeletion deletion;

  final bool signedOut;

  final bool sessionEnded;

  @override
  List<Object?> get props => accountStateProps(this);
}

enum AccountStatus { loading, ready, failure }

enum DeletePrompt { none, confirm, patientChoice, lastManager }

extension AccountStateCopy on AccountState {
  AccountState copyWith({
    AccountStatus? status,
    AccountSummary? account,
    List<CareCircleSummary>? circles,
    List<SentCircleRequest>? sent,
    String? messageKey,
    String? errorKey,
    String? noticeKey,
    bool clearMessages = false,
    Set<String>? busyIds,
    bool? deleting,
    DeletePrompt? deletePrompt,
    AccountDeletion? deletion,
    bool? signedOut,
    bool? sessionEnded,
  }) {
    return AccountState(
      status: status ?? this.status,
      account: account ?? this.account,
      circles: circles ?? this.circles,
      sent: sent ?? this.sent,
      messageKey: clearMessages ? null : (messageKey ?? this.messageKey),
      errorKey: clearMessages ? null : (errorKey ?? this.errorKey),
      noticeKey: clearMessages ? null : (noticeKey ?? this.noticeKey),
      busyIds: busyIds ?? this.busyIds,
      deleting: deleting ?? this.deleting,
      deletePrompt: deletePrompt ?? this.deletePrompt,
      deletion: deletion ?? this.deletion,
      signedOut: signedOut ?? this.signedOut,
      sessionEnded: sessionEnded ?? this.sessionEnded,
    );
  }
}

List<Object?> accountStateProps(AccountState state) => <Object?>[
  state.status,
  state.account,
  state.circles,
  state.sent,
  state.messageKey,
  state.errorKey,
  state.noticeKey,
  state.busyIds,
  state.deleting,
  state.deletePrompt,
  state.deletion,
  state.signedOut,
  state.sessionEnded,
];
