import 'package:app/features/circles/data/repositories/patient_zone.dart';
import 'package:app/features/circles/domain/repositories/circle_requests_repository.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/circles/data/datasources/circle_requests_remote_data_source.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_exceptions.dart';
import 'package:app/core/network/api_error_body.dart';
import 'package:app/core/utils/device_zone.dart';
import 'package:app/features/circles/data/models/circle_request_model.dart';
import 'package:app/features/circles/data/models/complete_circle_request_model.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/complete_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/previous_notification.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

class CircleRequestsRepositoryImpl
    with RepositoryGuard
    implements CircleRequestsRepository {
  const CircleRequestsRepositoryImpl(this._remote, this._deviceZone);

  final BaseCircleRequestsRemoteDataSource _remote;
  final DeviceZone _deviceZone;

  @override
  Future<Result<SentCircleRequest, Failure>> sendCircleRequest(
    NewCircleRequest request,
  ) => guard(() async {
    final sent = await _remote.sendCircleRequest(
      NewCircleRequestModel(request),
    );
    return sent.toEntity();
  }, failure: _requestFailure);

  @override
  Future<Result<CircleInbox, Failure>> getInbox() => guard(() async {
    final lists = _remote.getCircleRequests();
    final invitations = _remote.getInvitations();
    final previous = _previousNotifications();
    // Keeps the first error as it is so the user reads its real reason
    await Future.wait(<Future<void>>[lists, invitations]);
    final requests = await lists;
    return CircleInbox(
      sent: requests.sent,
      received: requests.received,
      invitations: await invitations,
      previous: await previous,
    );
  });

  // The inbox still opens without the old notifications
  Future<List<PreviousNotification>> _previousNotifications() async {
    final result = await guard(_remote.getPreviousNotifications);
    return result.tryGetSuccess() ?? const <PreviousNotification>[];
  }

  @override
  Future<Result<CircleRequestStatus, Failure>> respondToRequest(
    String id, {
    required bool accept,
  }) => guard(() async {
    final answer = await _remote.respondToRequest(id, accept: accept);
    return answer.toEntity().status;
  }, failure: _replyFailure);

  @override
  Future<Result<String?, Failure>> respondToInvitation(
    String id, {
    required bool accept,
  }) => guard(
    () => _remote.respondToInvitation(id, accept: accept),
    failure: _replyFailure,
  );

  @override
  Future<Result<(CareCircleSummary, CircleAppMode), Failure>> completeRequest(
    String id,
    CompleteCircleRequest request,
  ) => guard(() async {
    final String zone = await patientZone(request.city, _deviceZone);
    final created = await _remote.completeRequest(
      id,
      CompleteCircleRequestModel(request, zone),
    );
    return (created.toEntity(), created.accountAppMode);
  }, failure: _replyFailure);

  @override
  Future<Result<void, Failure>> cancelRequest(String id) =>
      guard(() => _remote.cancelRequest(id), failure: _replyFailure);
}

Failure _requestFailure(Object error) {
  return switch (apiErrorCodeOf(error)) {
    ApiErrorCodes.alreadyHasCircle => const PatientHasCircleFailure(),
    ApiErrorCodes.selfRequest => const SelfRequestFailure(),
    ApiErrorCodes.profileIncomplete => const ProfileIncompleteFailure(),
    ApiErrorCodes.modeConflict => const ModeConflictFailure(),
    ApiErrorCodes.tooManyCircles => const TooManyCirclesFailure(),
    _ => FailureExceptions.getException(error),
  };
}

Failure _replyFailure(Object error) {
  return switch (apiErrorCodeOf(error)) {
    ApiErrorCodes.requestNotPending ||
    ApiErrorCodes.requestNotCancelable ||
    ApiErrorCodes.invitationNotPending ||
    ApiErrorCodes.alreadyManager ||
    ApiErrorCodes.consentRequired => const RequestUnavailableFailure(),
    ApiErrorCodes.alreadyHasCircle => const AlreadyHasCircleFailure(),
    ApiErrorCodes.acceptedRequestExists => const AcceptedRequestExistsFailure(),
    ApiErrorCodes.modeConflict => const ReplyModeConflictFailure(),
    ApiErrorCodes.tooManyCircles => const TooManyCirclesFailure(),
    ApiErrorCodes.profileIncomplete => const ProfileIncompleteFailure(),
    _ => FailureExceptions.getException(error),
  };
}
