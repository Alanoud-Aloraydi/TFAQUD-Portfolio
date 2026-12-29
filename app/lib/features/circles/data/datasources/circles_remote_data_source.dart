import 'package:app/features/circles/domain/entities/edit_access.dart';
import 'package:app/core/network/account_endpoints.dart';
import 'package:app/core/network/circle_endpoints.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/features/circles/data/models/circle_overview_model.dart';
import 'package:app/features/circles/data/models/new_patient_circle_model.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';

abstract interface class BaseCirclesRemoteDataSource {
  Future<AccountModel> getAccount();

  Future<CircleOverviewModel> getCircleOverview(String circleId);

  Future<void> deleteAccount(AccountDeletion deletion);

  Future<CircleModel> createSelfCircle(NewSelfCircleModel body);

  Future<CircleModel> createPatientCircle(NewPatientCircleModel body);

  Future<void> renameCircle(String circleId, String name);

  Future<void> inviteManager(String circleId, String addressee);

  Future<void> resendManagerInvitation(String circleId, String invitationId);

  Future<void> cancelManagerInvitation(String circleId, String invitationId);

  Future<void> setMemberEditAccess(
    String circleId,
    String accountId, {
    required CareArea area,
    required bool allowed,
  });

  Future<void> removeMember(String circleId, String accountId);

  Future<void> handOverLeadership(String circleId, String accountId);

  Future<void> leaveCircle(String circleId, {required bool confirmDelete});
}

class CirclesRemoteDataSource implements BaseCirclesRemoteDataSource {
  const CirclesRemoteDataSource(this._client);

  final DioClient _client;

  @override
  Future<AccountModel> getAccount() async {
    final response = await _client.get(AccountEndpoints.account);
    return AccountModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<CircleOverviewModel> getCircleOverview(String circleId) async {
    final response = await _client.get(CircleEndpoints.circle(circleId));
    return CircleOverviewModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteAccount(AccountDeletion deletion) async {
    final PatientChoice? choice = deletion.patientChoice;
    final Map<String, dynamic> body = <String, dynamic>{
      if (choice != null)
        'patient_choice': choice == PatientChoice.delete
            ? 'delete'
            : 'continue',
      if (deletion.deleteLastManagedCircles)
        'delete_last_managed_circles': true,
    };
    // An account with no circles sends no body
    await _client.delete(
      AccountEndpoints.account,
      data: body.isEmpty ? null : body,
    );
  }

  @override
  Future<CircleModel> createSelfCircle(NewSelfCircleModel body) async {
    final response = await _client.post(
      CircleEndpoints.selfCircle,
      data: body.toJson(),
    );
    return CircleModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<CircleModel> createPatientCircle(NewPatientCircleModel body) async {
    final response = await _client.post(
      CircleEndpoints.patientCircle,
      data: body.toJson(),
    );
    return CircleModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> inviteManager(String circleId, String addressee) async {
    await _client.post(
      CircleEndpoints.circleInvitations(circleId),
      data: <String, String>{'addressee': addressee},
    );
  }

  @override
  Future<void> resendManagerInvitation(
    String circleId,
    String invitationId,
  ) async {
    await _client.post(
      CircleEndpoints.resendCircleInvitation(circleId, invitationId),
    );
  }

  @override
  Future<void> cancelManagerInvitation(
    String circleId,
    String invitationId,
  ) async {
    await _client.delete(
      CircleEndpoints.circleInvitation(circleId, invitationId),
    );
  }

  @override
  Future<void> renameCircle(String circleId, String name) async {
    await _client.patch(
      CircleEndpoints.circle(circleId),
      data: <String, String>{'name': name},
    );
  }

  @override
  Future<void> setMemberEditAccess(
    String circleId,
    String accountId, {
    required CareArea area,
    required bool allowed,
  }) async {
    await _client.patch(
      CircleEndpoints.circleMember(circleId, accountId),
      data: <String, Object>{
        'edit_access': <String, bool>{area.name: allowed},
      },
    );
  }

  @override
  Future<void> handOverLeadership(String circleId, String accountId) async {
    await _client.put(
      CircleEndpoints.circleLeader(circleId),
      data: <String, String>{'account_id': accountId},
    );
  }

  @override
  Future<void> removeMember(String circleId, String accountId) async {
    await _client.delete(CircleEndpoints.circleMember(circleId, accountId));
  }

  @override
  Future<void> leaveCircle(
    String circleId, {
    required bool confirmDelete,
  }) async {
    await _client.post(
      CircleEndpoints.leaveCircle(circleId),
      data: <String, bool>{'confirm_delete': confirmDelete},
    );
  }
}
