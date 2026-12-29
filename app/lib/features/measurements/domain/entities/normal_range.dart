import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:equatable/equatable.dart';

export 'package:app/features/measurements/domain/entities/measurement_version.dart';

class NormalRange extends Equatable {
  const NormalRange({
    required this.kind,
    required this.profile,
    required this.bands,
    this.state,
  });

  final MeasurementKind kind;
  final String profile;
  final String? state;
  final List<NormalBand> bands;

  NormalBand band(MeasurementLevel level) =>
      bands.firstWhere((band) => band.level == level);

  NormalBand get normal => band(MeasurementLevel.normal);

  MeasurementLevel levelOf(int value, [int? diastolic]) {
    if (kind == MeasurementKind.glucose) {
      for (final NormalBand item in bands) {
        if ((item.glucoseHigh ?? value) >= value) return item.level;
      }
      return MeasurementLevel.high;
    }
    final NormalBand high = band(MeasurementLevel.high);
    final NormalBand low = band(MeasurementLevel.low);
    final NormalBand normal = this.normal;
    final int second = diastolic ?? 0;
    if (value >= high.systolicLow! || second >= high.diastolicLow!) {
      return MeasurementLevel.high;
    }
    if (value <= low.systolicHigh! || second <= low.diastolicHigh!) {
      return MeasurementLevel.low;
    }
    if (value > normal.systolicHigh! || second > normal.diastolicHigh!) {
      return MeasurementLevel.elevated;
    }
    return MeasurementLevel.normal;
  }

  @override
  List<Object?> get props => [kind, profile, state, bands];
}

String normalRangeState(String? state) =>
    state == 'fasting' || state == 'before_meal' ? 'fasting' : 'after_meal';

class ReadingRange extends Equatable {
  const ReadingRange({required this.profile, required this.normal, this.state});

  final String profile;
  final String? state;
  final NormalBand normal;

  @override
  List<Object?> get props => [profile, state, normal];
}

class NormalBand extends Equatable {
  const NormalBand({
    required this.level,
    this.glucoseLow,
    this.glucoseHigh,
    this.systolicLow,
    this.systolicHigh,
    this.diastolicLow,
    this.diastolicHigh,
  });

  final MeasurementLevel level;
  final int? glucoseLow;
  final int? glucoseHigh;
  final int? systolicLow;
  final int? systolicHigh;
  final int? diastolicLow;
  final int? diastolicHigh;

  @override
  List<Object?> get props => [
    level,
    glucoseLow,
    glucoseHigh,
    systolicLow,
    systolicHigh,
    diastolicLow,
    diastolicHigh,
  ];
}

class NormalRanges extends Equatable {
  const NormalRanges({required this.conditions, required this.ranges});

  final List<String> conditions;
  final List<NormalRange> ranges;

  NormalRange? of(MeasurementKind kind, [String? state]) {
    final String? group = kind == MeasurementKind.bp
        ? null
        : normalRangeState(state);
    return ranges
        .where((range) => range.kind == kind && range.state == group)
        .firstOrNull;
  }

  @override
  List<Object?> get props => [conditions, ranges];
}
