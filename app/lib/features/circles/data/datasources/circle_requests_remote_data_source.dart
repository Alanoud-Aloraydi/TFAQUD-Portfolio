import 'package:app/core/network/circle_endpoints.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/features/circles/data/models/circle_overview_model.dart';
import 'package:app/features/circles/data/models/circle_request_model.dart';
import 'package:app/features/circles/data/models/complete_circle_request_model.dart';
import 'package:app/features/circles/domain/entities/previous_notification.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';

abstract interface class BaseCircleRequestsRemoteDataSource {
  Future<SentCircleRequestModel> sendCircleRequest(NewCircleRequestModel body);

  Future<CircleRequestsModel> getCircleRequests();

  Future<List<ReceivedInvitation>> getInvitations();

  Future<List<PreviousNotification>> getPreviousNotifications();

  Future<SentCircleRequestModel> respondToRequest(
    String id, {
    required bool accept,
  });

  Future<String?> respondToInvitation(String id, {required bool accept});

  Future<CircleModel> completeRequest(
    String id,
    CompleteCircleRequestModel body,
  );

  Future<void> cancelRequest(String id);
}

class CircleRequestsRemoteDataSource
    implements BaseCircleRequestsRemoteDataSource {
  const CircleRequestsRemoteDataSource(this._client);

  final DioClient _client;

  @override
  Future<SentCircleRequestModel> sendCircleRequest(
    NewCircleRequestModel body,
  ) async {
    final response = await _client.post(
      CircleRequestEndpoints.circleRequests,
      data: body.toJson(),
    );
    return SentCircleRequestModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<CircleRequestsModel> getCircleRequests() async {
    final response = await _client.get(CircleRequestEndpoints.circleRequests);
    return CircleRequestsModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<ReceivedInvitation>> getInvitations() async {
    final response = await _client.get(CircleRequestEndpoints.invitations);
    return ReceivedInvitationsModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<List<PreviousNotification>> getPreviousNotifications() async {
    final response = await _client.get(
      CircleRequestEndpoints.previousNotifications,
    );
    return PreviousNotificationsModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<SentCircleRequestModel> respondToRequest(
    String id, {
    required bool accept,
  }) async {
    final response = await _client.post(
      CircleRequestEndpoints.respondCircleRequest(id),
      data: <String, dynamic>{'accept': accept},
    );
    return SentCircleRequestModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<String?> respondToInvitation(String id, {required bool accept}) async {
    final response = await _client.post(
      CircleRequestEndpoints.respondInvitation(id),
      data: <String, dynamic>{'accept': accept},
    );
    final Map<String, dynamic> body = response.data as Map<String, dynamic>;
    final Map<String, dynamic> invitation =
        body['invitation'] as Map<String, dynamic>;
    return invitation['care_circle_id'] as String?;
  }

  @override
  Future<CircleModel> completeRequest(
    String id,
    CompleteCircleRequestModel body,
  ) async {
    final response = await _client.post(
      CircleRequestEndpoints.completeCircleRequest(id),
      data: body.toJson(),
    );
    return CircleModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> cancelRequest(String id) async {
    await _client.delete(CircleRequestEndpoints.circleRequest(id));
  }
}
