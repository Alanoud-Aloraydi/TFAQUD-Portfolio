import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:equatable/equatable.dart';

class ExtraDose extends Equatable {
  const ExtraDose({
    required this.id,
    required this.planId,
    required this.takenAt,
    required this.doseValue,
    required this.doseUnit,
    this.recordedByAccountId,
    this.recordedByName,
    this.recordedByAvatarCode,
  });

  final String id;
  final String planId;

  final DateTime takenAt;
  final double doseValue;
  final DoseUnit doseUnit;

  final String? recordedByAccountId;
  final String? recordedByName;
  final String? recordedByAvatarCode;

  @override
  List<Object?> get props => [
    id,
    planId,
    takenAt,
    doseValue,
    doseUnit,
    recordedByAccountId,
    recordedByName,
    recordedByAvatarCode,
  ];
}

class ExtraDoseDraft extends Equatable {
  const ExtraDoseDraft({
    required this.planId,
    required this.takenAt,
    required this.doseValue,
    required this.doseUnit,
  });

  final String planId;
  final DateTime takenAt;
  final double doseValue;
  final DoseUnit doseUnit;

  @override
  List<Object?> get props => [planId, takenAt, doseValue, doseUnit];
}
