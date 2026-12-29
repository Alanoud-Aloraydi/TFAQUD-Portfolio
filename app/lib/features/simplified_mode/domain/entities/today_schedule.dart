import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/recordable_now.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/simplified_mode/domain/entities/reminder_payload.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';

class TodaySchedule {
  TodaySchedule._({
    required List<TodayTask> tasks,
    required this.firstDoseTomorrow,
    required this.upcomingAppointment,
    required this.wallNow,
  }) : tasks = List<TodayTask>.unmodifiable(tasks);

  factory TodaySchedule.build({
    required PatientClock clock,
    required DateTime now,
    required List<DoseOccurrence> doses,
    required List<MeasurementOccurrence> measurements,
    required List<CareAppointment> appointments,
  }) {
    final DateTime wall = clock.wallTime(now);
    final DateTime today = scheduleDay(wall);
    final List<TodayTask> raw = <TodayTask>[
      for (final DoseOccurrence dose in doses)
        if (isSameDate(dose.scheduledOn, today))
          TodayTask.medication(dose, todayDoseStatus(dose, wall)),
      // A measurement nobody recorded leaves once the next of its kind is due
      for (final MeasurementOccurrence item in measurements)
        if (isSameDate(item.scheduledOn, today) &&
            (item.record != null || !item.supersededAt(wall)))
          TodayTask.measurement(item, todayMeasurementStatus(item, now)),
      for (final CareAppointment item in appointments)
        if (isSameDate(item.scheduledOn, today) &&
            item.status != AppointmentStatus.cancelled)
          TodayTask.appointment(item, todayAppointmentStatus(item, wall)),
    ]..sort(todayTaskOrder);

    final List<TodayTask> tasks = List<TodayTask>.of(raw);
    final int next = tasks.indexWhere(
      (task) => task.status == TodayTaskStatus.later,
    );
    if (next != -1) tasks[next] = tasks[next].withStatus(TodayTaskStatus.next);

    return TodaySchedule._(
      tasks: tasks,
      firstDoseTomorrow: firstDoseOn(doses, addDays(today, 1)),
      upcomingAppointment: nextAppointment(appointments, wall),
      wallNow: wall,
    );
  }

  final List<TodayTask> tasks;

  final DoseOccurrence? firstDoseTomorrow;

  final CareAppointment? upcomingAppointment;

  final DateTime wallNow;
}

enum HomeFocus { lateDose, task, allDone, empty }

extension TodayScheduleRecording on TodaySchedule {
  TodayTask? taskToRecord(TodayTaskKind kind) {
    final TodayTask? due = tasks
        .where(
          (task) =>
              task.kind == kind &&
              task.status != TodayTaskStatus.done &&
              !task.scheduledAt.isAfter(wallNow),
        )
        .lastOrNull;
    if (due != null) return due;
    final TodayTask? coming = next;
    if (coming != null && coming.kind == kind && canRecord(coming)) {
      return coming;
    }
    return null;
  }

  TodayTask? reminderTask(ReminderRequest request, String circleId) {
    if (request.kind == TodayTaskKind.appointment) return null;
    final String? key = request.taskKey;
    if (key == null) return taskToRecord(request.kind);
    return tasks
        .where(
          (task) =>
              task.status != TodayTaskStatus.done &&
              task.snoozeKey(circleId) == key,
        )
        .firstOrNull;
  }

  bool canRecord(TodayTask task) => canRecordOccurrence(
    resolved: task.status == TodayTaskStatus.done,
    scheduledAt: task.scheduledAt,
    now: wallNow,
  );
}

extension TodayScheduleFocus on TodaySchedule {
  int get total => tasks.length;

  int get doneCount =>
      tasks.where((task) => task.status == TodayTaskStatus.done).length;

  TodayTask? get next =>
      tasks.where((task) => task.status == TodayTaskStatus.next).firstOrNull;

  TodayTask? get lateDose => tasks
      .where(
        (task) =>
            task.kind == TodayTaskKind.medication &&
            task.status == TodayTaskStatus.late,
      )
      .lastOrNull;

  HomeFocus get focus {
    if (lateDose != null) return HomeFocus.lateDose;
    if (focusTask != null) return HomeFocus.task;
    if (tasks.isEmpty) return HomeFocus.empty;
    return HomeFocus.allDone;
  }

  TodayTask? get focusTask =>
      lateDose ??
      next ??
      tasks.where((task) => task.status == TodayTaskStatus.late).lastOrNull;
}
