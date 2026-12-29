import 'package:app/features/circles/data/repositories/patient_zone.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_exceptions.dart';
import 'package:app/core/network/api_error_body.dart';
import 'package:app/features/circles/data/datasources/circles_remote_data_source.dart';
import 'package:app/core/utils/device_zone.dart';
import 'package:app/features/circles/data/models/new_patient_circle_model.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_self_circle.dart';
import 'package:app/features/circles/domain/repositories/circles_repository.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

class CirclesRepositoryImpl with RepositoryGuard implements CirclesRepository {
  const CirclesRepositoryImpl(this._remote, this._deviceZone);

  final BaseCirclesRemoteDataSource _remote;
  final DeviceZone _deviceZone;

  @override
  Future<Result<AccountSummary, Failure>> getAccount() =>
      guard(() async => (await _remote.getAccount()).toEntity());

  @override
  Future<Result<CircleOverview, Failure>> getCircleOverview(String circleId) =>
      guard(() async => (await _remote.getCircleOverview(circleId)).overview);

  @override
  Future<Result<void, Failure>> deleteAccount(AccountDeletion deletion) =>
      guard(() => _remote.deleteAccount(deletion), failure: _deletionFailure);

  @override
  Future<Result<CareCircleSummary, Failure>> createSelfCircle(
    NewSelfCircle circle,
  ) => guard(() async {
    final String zone = await patientZone(circle.city, _deviceZone);
    final created = await _remote.createSelfCircle(
      NewSelfCircleModel(circle, zone),
    );
    return created.toEntity();
  }, failure: _creationFailure);

  @override
  Future<Result<CareCircleSummary, Failure>> createPatientCircle(
    NewPatientCircle circle,
  ) => guard(() async {
    final String zone = await patientZone(circle.city, _deviceZone);
    final created = await _remote.createPatientCircle(
      NewPatientCircleModel(circle, zone),
    );
    return created.toEntity();
  }, failure: _creationFailure);

  @override
  Future<Result<void, Failure>> renameCircle(String circleId, String name) =>
      guard(() => _remote.renameCircle(circleId, name));

  @override
  Future<Result<void, Failure>> inviteManager(
    String circleId,
    String addressee,
  ) => guard(
    () => _remote.inviteManager(circleId, addressee),
    failure: _inviteFailure,
  );

  @override
  Future<Result<void, Failure>> resendManagerInvitation(
    String circleId,
    String invitationId,
  ) => guard(
    () => _remote.resendManagerInvitation(circleId, invitationId),
    failure: _invitationFailure,
  );

  @override
  Future<Result<void, Failure>> cancelManagerInvitation(
    String circleId,
    String invitationId,
  ) => guard(
    () => _remote.cancelManagerInvitation(circleId, invitationId),
    failure: _invitationFailure,
  );

  @override
  Future<Result<void, Failure>> setMemberEditAccess(
    String circleId,
    String accountId, {
    required CareArea area,
    required bool allowed,
  }) => guard(
    () => _remote.setMemberEditAccess(
      circleId,
      accountId,
      area: area,
      allowed: allowed,
    ),
  );

  @override
  Future<Result<void, Failure>> handOverLeadership(
    String circleId,
    String accountId,
  ) => guard(() => _remote.handOverLeadership(circleId, accountId));

  @override
  Future<Result<void, Failure>> removeMember(
    String circleId,
    String accountId,
  ) => guard(() => _remote.removeMember(circleId, accountId));

  @override
  Future<Result<void, Failure>> leaveCircle(
    String circleId, {
    required bool confirmDelete,
  }) => guard(
    () => _remote.leaveCircle(circleId, confirmDelete: confirmDelete),
    failure: _leaveFailure,
  );
}

Failure _deletionFailure(Object error) => switch (apiErrorCodeOf(error)) {
  ApiErrorCodes.patientChoiceRequired => const PatientChoiceRequiredFailure(),
  ApiErrorCodes.lastManager => const LastManagerFailure(),
  _ => FailureExceptions.getException(error),
};

Failure _inviteFailure(Object error) => switch (apiErrorCodeOf(error)) {
  ApiErrorCodes.selfInvitation => const SelfInvitationFailure(),
  ApiErrorCodes.alreadyManager => const AlreadyManagerFailure(),
  _ => FailureExceptions.getException(error),
};

Failure _leaveFailure(Object error) => switch (apiErrorCodeOf(error)) {
  ApiErrorCodes.confirmationRequired => const LeaveDeletesCircleFailure(),
  _ => FailureExceptions.getException(error),
};

Failure _creationFailure(Object error) {
  return switch (apiErrorCodeOf(error)) {
    ApiErrorCodes.alreadyHasCircle => const AlreadyHasCircleFailure(),
    ApiErrorCodes.profileIncomplete => const ProfileIncompleteFailure(),
    ApiErrorCodes.modeConflict => const ModeConflictFailure(),
    ApiErrorCodes.tooManyCircles => const TooManyCirclesFailure(),
    _ => FailureExceptions.getException(error),
  };
}

Failure _invitationFailure(Object error) {
  final Failure failure = FailureExceptions.getException(error);
  return switch (apiErrorCodeOf(error)) {
    ApiErrorCodes.invitationNotPending ||
    ApiErrorCodes.invitationNotCancelable =>
      const InvitationUnavailableFailure(),
    _ when failure is NotFoundFailure => const InvitationUnavailableFailure(),
    _ => failure,
  };
}
