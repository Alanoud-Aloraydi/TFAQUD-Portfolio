import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:equatable/equatable.dart';

enum SimplifiedMeasurementStatus { loading, ready, failure }

class SimplifiedMeasurementState extends Equatable {
  const SimplifiedMeasurementState({
    this.task,
    this.status = SimplifiedMeasurementStatus.loading,
    this.saving = false,
    this.messageKey,
    this.saved,
    this.recent = const <MeasurementReading>[],
  });

  final MeasurementOccurrence? task;
  final SimplifiedMeasurementStatus status;
  final bool saving;

  final String? messageKey;

  final List<MeasurementReading> recent;

  final MeasurementReading? saved;

  List<MeasurementKind> get kinds => task != null
      ? <MeasurementKind>[task!.kind]
      : const <MeasurementKind>[MeasurementKind.bp, MeasurementKind.glucose];

  SimplifiedMeasurementState copyWith({
    SimplifiedMeasurementStatus? status,
    bool? saving,
    String? messageKey,
    bool clearMessage = false,
    MeasurementReading? saved,
    List<MeasurementReading>? recent,
  }) {
    return SimplifiedMeasurementState(
      task: task,
      recent: recent ?? this.recent,
      status: status ?? this.status,
      saving: saving ?? this.saving,
      messageKey: clearMessage ? null : (messageKey ?? this.messageKey),
      saved: saved ?? this.saved,
    );
  }

  @override
  List<Object?> get props => [task, status, saving, messageKey, saved, recent];
}
