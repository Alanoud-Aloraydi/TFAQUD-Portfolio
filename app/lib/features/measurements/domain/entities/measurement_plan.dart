import 'package:app/core/constants/plan_status.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:equatable/equatable.dart';

class MeasurementPlan extends Equatable {
  const MeasurementPlan({
    required this.id,
    required this.kind,
    required this.version,
    required this.history,
    this.pendingVersion,
    this.stoppedAt,
    this.createdByAccountId,
    this.createdByName,
    this.createdByAvatarCode,
    this.lastEditedByName,
    this.lastEditedByAccountId,
    this.lastEditedByAvatarCode,
  });

  final String id;
  final MeasurementKind kind;
  final MeasurementVersion version;
  final MeasurementVersion? pendingVersion;
  final List<MeasurementVersion> history;
  final DateTime? stoppedAt;

  final String? createdByAccountId;
  final String? createdByName;
  final String? createdByAvatarCode;

  final String? lastEditedByName;
  final String? lastEditedByAccountId;
  final String? lastEditedByAvatarCode;

  @override
  List<Object?> get props => [
    id,
    kind,
    version,
    pendingVersion,
    history,
    stoppedAt,
    createdByAccountId,
    createdByName,
    createdByAvatarCode,
    lastEditedByName,
    lastEditedByAccountId,
    lastEditedByAvatarCode,
  ];
}

// A measurement plan has no end date so it never completes
extension MeasurementPlanStatus on MeasurementPlan {
  PlanStatus statusOn(DateTime day) {
    if (stoppedAt != null) return PlanStatus.stopped;
    if (version.effectiveFromOn.isAfter(day)) return PlanStatus.scheduled;
    return PlanStatus.active;
  }
}
