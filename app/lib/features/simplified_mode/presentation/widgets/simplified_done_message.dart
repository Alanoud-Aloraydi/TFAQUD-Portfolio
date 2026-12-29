import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/simplified_mode/presentation/widgets/measurement_verdict.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_texts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

sealed class SimplifiedDoneMessage {
  const SimplifiedDoneMessage();

  const factory SimplifiedDoneMessage.doseTaken(String name, DateTime at) =
      SimplifiedDoneDoseTaken;

  const factory SimplifiedDoneMessage.doseSkipped(String name) =
      SimplifiedDoneDoseSkipped;

  const factory SimplifiedDoneMessage.glucose(
    int value, {
    MeasurementLevel? level,
  }) = SimplifiedDoneGlucose;

  const factory SimplifiedDoneMessage.bloodPressure(
    int upper,
    int lower, {
    MeasurementLevel? level,
  }) = SimplifiedDoneBloodPressure;

  const factory SimplifiedDoneMessage.visitAttended(String title) =
      SimplifiedDoneVisitAttended;

  String text(BuildContext context);

  MeasurementVerdict? get verdict => null;
}

class SimplifiedDoneDoseTaken extends SimplifiedDoneMessage {
  const SimplifiedDoneDoseTaken(this.name, this.at);

  final String name;
  final DateTime at;

  @override
  String text(BuildContext context) {
    return context.tr(
      'simplified_mode.done_dose',
      args: <String>[name, simplifiedClockAt(context, at)],
    );
  }
}

class SimplifiedDoneDoseSkipped extends SimplifiedDoneMessage {
  const SimplifiedDoneDoseSkipped(this.name);

  final String name;

  @override
  String text(BuildContext context) =>
      context.tr('simplified_mode.done_skipped', args: <String>[name]);
}

class SimplifiedDoneGlucose extends SimplifiedDoneMessage {
  const SimplifiedDoneGlucose(this.value, {this.level});

  final int value;
  final MeasurementLevel? level;

  @override
  String text(BuildContext context) =>
      context.tr('simplified_mode.done_glucose', args: <String>['$value']);

  @override
  MeasurementVerdict? get verdict => switch (level) {
    final MeasurementLevel level => (
      kind: MeasurementKind.glucose,
      level: level,
    ),
    null => null,
  };
}

class SimplifiedDoneBloodPressure extends SimplifiedDoneMessage {
  const SimplifiedDoneBloodPressure(this.upper, this.lower, {this.level});

  final int upper;
  final int lower;
  final MeasurementLevel? level;

  @override
  String text(BuildContext context) =>
      context.tr('simplified_mode.done_bp', args: <String>['$upper', '$lower']);

  @override
  MeasurementVerdict? get verdict => switch (level) {
    final MeasurementLevel level => (kind: MeasurementKind.bp, level: level),
    null => null,
  };
}

class SimplifiedDoneVisitAttended extends SimplifiedDoneMessage {
  const SimplifiedDoneVisitAttended(this.title);

  final String title;

  @override
  String text(BuildContext context) =>
      context.tr('simplified_mode.done_attended', args: <String>[title]);
}
