import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_schedule.dart';
import 'package:equatable/equatable.dart';

enum SimplifiedModeStatus { loading, ready, failure }

class SimplifiedModeState extends Equatable {
  SimplifiedModeState({
    required this.now,
    this.status = SimplifiedModeStatus.loading,
    this.day,
    this.messageKey,
    this.saving = false,
    this.snoozes = const <String, TaskSnooze>{},
  });

  final SimplifiedModeStatus status;

  final SimplifiedDay? day;

  final DateTime now;

  final String? messageKey;

  final bool saving;

  final Map<String, TaskSnooze> snoozes;

  late final TodaySchedule? schedule = switch (day) {
    final SimplifiedDay value => TodaySchedule.build(
      clock: value.clock,
      now: now,
      doses: value.doses,
      measurements: value.measurements,
      appointments: value.appointments,
    ),
    null => null,
  };

  @override
  List<Object?> get props => [status, day, now, messageKey, saving, snoozes];
}

extension SimplifiedModeStateCopy on SimplifiedModeState {
  SimplifiedModeState copyWith({
    SimplifiedModeStatus? status,
    SimplifiedDay? day,
    DateTime? now,
    String? messageKey,
    bool clearMessage = false,
    bool? saving,
    Map<String, TaskSnooze>? snoozes,
  }) {
    return SimplifiedModeState(
      status: status ?? this.status,
      day: day ?? this.day,
      now: now ?? this.now,
      messageKey: clearMessage ? null : (messageKey ?? this.messageKey),
      saving: saving ?? this.saving,
      snoozes: snoozes ?? this.snoozes,
    );
  }
}
