import 'package:app/features/circles/domain/repositories/circle_requests_repository.dart';

import 'dart:async';

import 'package:app/core/errors/failure.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:app/features/circles/domain/entities/complete_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

class CircleRequestsUseCase {
  const CircleRequestsUseCase(this._repository);

  final CircleRequestsRepository _repository;

  Future<Result<SentCircleRequest, Failure>> sendCircleRequest(
    NewCircleRequest request,
  ) => _repository.sendCircleRequest(request);

  Future<Result<CircleInbox, Failure>> getInbox() => _repository.getInbox();

  Future<Result<CircleRequestStatus, Failure>> respondToRequest(
    String id, {
    required bool accept,
  }) => _repository.respondToRequest(id, accept: accept);

  Future<Result<String?, Failure>> respondToInvitation(
    String id, {
    required bool accept,
  }) => _repository.respondToInvitation(id, accept: accept);

  Future<Result<(CareCircleSummary, CircleAppMode), Failure>> completeRequest(
    String id,
    CompleteCircleRequest request,
  ) => _repository.completeRequest(id, request);

  Future<Result<void, Failure>> cancelRequest(String id) =>
      _repository.cancelRequest(id);
}
