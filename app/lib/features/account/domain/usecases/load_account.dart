import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:multiple_result/multiple_result.dart';

// A null part means its own read failed and the caller keeps what it had
typedef AccountOverview = ({
  AccountSummary account,
  List<CareCircleSummary>? circles,
  List<SentCircleRequest>? waiting,
});

class LoadAccount {
  const LoadAccount(this._circles, this._requests, this._myCircles);

  final CirclesUseCase _circles;
  final CircleRequestsUseCase _requests;
  final MyCirclesUseCase _myCircles;

  Future<Result<AccountOverview, Failure>> call() async {
    final (account, inbox, mine) = await (
      _circles.getAccount(),
      _requests.getInbox(),
      _myCircles.getMyCircles(),
    ).wait;
    return account.when(
      (AccountSummary summary) => Success((
        account: summary,
        circles: mine.tryGetSuccess()?.circles,
        waiting: inbox.tryGetSuccess() == null
            ? null
            : waitingRequests(inbox.tryGetSuccess()!),
      )),
      Error.new,
    );
  }

  static List<SentCircleRequest> waitingRequests(CircleInbox inbox) =>
      <SentCircleRequest>[
        for (final SentCircleRequest sent in inbox.sent)
          if (sent.status == CircleRequestStatus.pending ||
              sent.status == CircleRequestStatus.accepted)
            sent,
      ];
}
