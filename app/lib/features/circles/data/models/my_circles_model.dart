import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';

class MyCirclesModel {
  const MyCirclesModel(this._entity);

  final MyCircles _entity;

  factory MyCirclesModel.fromJson(Map<String, dynamic> json) {
    final account = json['account'] as Map<String, dynamic>;
    final circles = json['care_circles'] as List<dynamic>;
    return MyCirclesModel(
      MyCircles(
        accountId: account['id'] as String,
        displayName: account['display_name'] as String?,
        profileComplete: account['profile_complete'] as bool,
        avatarCode: account['avatar_code'] as String?,
        latitude: (account['latitude'] as num?)?.toDouble(),
        longitude: (account['longitude'] as num?)?.toDouble(),
        circles: circles.map((item) {
          final circle = item as Map<String, dynamic>;
          return CareCircleSummary(
            id: circle['id'] as String,
            name: circle['name'] as String,
            canManageMedications:
                circle['can_manage_medications'] as bool? ?? false,
            canManageMeasurements: circle['can_manage_measurements'] as bool?,
            canManageAppointments: circle['can_manage_appointments'] as bool?,
            patientAvatarCode: circle['patient_avatar_code'] as String?,
            isPatient: circle['is_patient'] as bool? ?? true,
            standsInForPatient:
                (circle['is_leader'] as bool? ?? false) &&
                !(circle['patient_has_account'] as bool? ?? true),
            patientName: circle['patient_name'] as String?,
            timeZone: circle['time_zone'] as String? ?? defaultPatientZone,
          );
        }).toList(),
      ),
    );
  }

  MyCircles toEntity() => _entity;
}
