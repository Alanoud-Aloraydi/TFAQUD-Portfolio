import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_self_circle.dart';
import 'package:app/features/circles/domain/repositories/circles_repository.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

class CirclesUseCase {
  const CirclesUseCase(this._repository);

  final CirclesRepository _repository;

  Future<Result<CircleOverview, Failure>> getCircleOverview(String circleId) =>
      _repository.getCircleOverview(circleId);

  Future<Result<void, Failure>> renameCircle(String circleId, String name) =>
      _repository.renameCircle(circleId, name);

  Future<Result<void, Failure>> inviteManager(
    String circleId,
    String addressee,
  ) => _repository.inviteManager(circleId, addressee);

  Future<Result<void, Failure>> resendManagerInvitation(
    String circleId,
    String invitationId,
  ) => _repository.resendManagerInvitation(circleId, invitationId);

  Future<Result<void, Failure>> cancelManagerInvitation(
    String circleId,
    String invitationId,
  ) => _repository.cancelManagerInvitation(circleId, invitationId);

  Future<Result<void, Failure>> setMemberEditAccess(
    String circleId,
    String accountId, {
    required CareArea area,
    required bool allowed,
  }) => _repository.setMemberEditAccess(
    circleId,
    accountId,
    area: area,
    allowed: allowed,
  );

  Future<Result<void, Failure>> handOverLeadership(
    String circleId,
    String accountId,
  ) => _repository.handOverLeadership(circleId, accountId);

  Future<Result<void, Failure>> removeMember(
    String circleId,
    String accountId,
  ) => _repository.removeMember(circleId, accountId);

  Future<Result<void, Failure>> leaveCircle(
    String circleId, {
    required bool confirmDelete,
  }) => _repository.leaveCircle(circleId, confirmDelete: confirmDelete);

  Future<Result<AccountSummary, Failure>> getAccount() =>
      _repository.getAccount();

  Future<Result<CareCircleSummary, Failure>> createSelfCircle(
    NewSelfCircle circle,
  ) => _repository.createSelfCircle(circle);

  Future<Result<CareCircleSummary, Failure>> createPatientCircle(
    NewPatientCircle circle,
  ) => _repository.createPatientCircle(circle);

  Future<Result<void, Failure>> deleteAccount(AccountDeletion deletion) =>
      _repository.deleteAccount(deletion);
}
