import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_self_circle.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

abstract interface class CirclesRepository {
  Future<Result<AccountSummary, Failure>> getAccount();

  Future<Result<CareCircleSummary, Failure>> createSelfCircle(
    NewSelfCircle circle,
  );

  Future<Result<CareCircleSummary, Failure>> createPatientCircle(
    NewPatientCircle circle,
  );

  Future<Result<void, Failure>> deleteAccount(AccountDeletion deletion);

  Future<Result<CircleOverview, Failure>> getCircleOverview(String circleId);

  Future<Result<void, Failure>> renameCircle(String circleId, String name);

  Future<Result<void, Failure>> inviteManager(
    String circleId,
    String addressee,
  );

  Future<Result<void, Failure>> resendManagerInvitation(
    String circleId,
    String invitationId,
  );

  Future<Result<void, Failure>> cancelManagerInvitation(
    String circleId,
    String invitationId,
  );

  Future<Result<void, Failure>> setMemberEditAccess(
    String circleId,
    String accountId, {
    required CareArea area,
    required bool allowed,
  });

  Future<Result<void, Failure>> removeMember(String circleId, String accountId);

  Future<Result<void, Failure>> handOverLeadership(
    String circleId,
    String accountId,
  );

  Future<Result<void, Failure>> leaveCircle(
    String circleId, {
    required bool confirmDelete,
  });
}
