import 'package:equatable/equatable.dart';

class MeasurementTime extends Equatable {
  const MeasurementTime({required this.time, this.measurementState});

  // «HH:mm» on the patient's wall clock
  final String time;

  final String? measurementState;

  @override
  List<Object?> get props => [time, measurementState];
}

class MeasurementVersion extends Equatable {
  const MeasurementVersion({
    required this.id,
    required this.number,
    required this.effectiveFromOn,
    required this.time,
    required this.weekdays,
    required this.missedAfterMinutes,
    this.times = const <MeasurementTime>[],
  });

  final String id;
  final int number;
  final DateTime effectiveFromOn;

  final String time;
  final List<int> weekdays;
  final int missedAfterMinutes;

  final List<MeasurementTime> times;

  List<MeasurementTime> get readingTimes =>
      times.isEmpty ? <MeasurementTime>[MeasurementTime(time: time)] : times;

  @override
  List<Object?> get props => [
    id,
    number,
    effectiveFromOn,
    time,
    weekdays,
    missedAfterMinutes,
    times,
  ];
}

enum MeasurementLevel { low, normal, elevated, high }
