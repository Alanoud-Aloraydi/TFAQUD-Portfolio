import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:equatable/equatable.dart';

enum CircleOverviewStatus { loading, ready, failure }

class CircleOverviewState extends Equatable {
  const CircleOverviewState({
    this.status = CircleOverviewStatus.loading,
    this.overview,
    this.medicalFile,
    this.errorKey,
    this.acting = false,
  });

  final CircleOverviewStatus status;
  final CircleOverview? overview;

  final MedicalFile? medicalFile;

  final String? errorKey;

  final bool acting;

  CircleOverviewState copyWith({
    CircleOverviewStatus? status,
    CircleOverview? overview,
    MedicalFile? medicalFile,
    String? errorKey,
    bool? acting,
  }) {
    return CircleOverviewState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      medicalFile: medicalFile ?? this.medicalFile,
      errorKey: errorKey ?? this.errorKey,
      acting: acting ?? this.acting,
    );
  }

  @override
  List<Object?> get props => [status, overview, medicalFile, errorKey, acting];
}
