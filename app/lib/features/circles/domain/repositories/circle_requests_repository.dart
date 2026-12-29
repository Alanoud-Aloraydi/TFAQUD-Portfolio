import 'package:app/core/errors/failure.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/domain/entities/circle_inbox.dart';
import 'package:app/features/circles/domain/entities/complete_circle_request.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:multiple_result/multiple_result.dart';

abstract interface class CircleRequestsRepository {
  Future<Result<SentCircleRequest, Failure>> sendCircleRequest(
    NewCircleRequest request,
  );

  Future<Result<CircleInbox, Failure>> getInbox();

  Future<Result<CircleRequestStatus, Failure>> respondToRequest(
    String id, {
    required bool accept,
  });

  Future<Result<String?, Failure>> respondToInvitation(
    String id, {
    required bool accept,
  });

  Future<Result<(CareCircleSummary, CircleAppMode), Failure>> completeRequest(
    String id,
    CompleteCircleRequest request,
  );

  Future<Result<void, Failure>> cancelRequest(String id);
}
