import 'package:app/features/reminders/domain/entities/tapped_item.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/domain/entities/item_keys.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_schedule.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:equatable/equatable.dart';

class ReminderRequest extends Equatable {
  const ReminderRequest(this.kind, {this.taskKey});

  ReminderRequest.of(TodayTask task, String circleId)
    : this(
        task.kind,
        taskKey:
            task.snoozeKey(circleId) ??
            appointmentItemKey(circleId, task.appointment!.id),
      );

  final TodayTaskKind kind;

  final String? taskKey;

  @override
  List<Object?> get props => [kind, taskKey];
}

CareAppointment? reminderAppointment(
  ReminderRequest request,
  SimplifiedDay day,
  TodaySchedule schedule,
) {
  final String? key = request.taskKey;
  if (key == null) return schedule.upcomingAppointment;
  for (final CareAppointment item in day.appointments) {
    if (item.status == AppointmentStatus.scheduled &&
        appointmentItemKey(day.circleId, item.id) == key) {
      return item;
    }
  }
  return null;
}

ReminderRequest? reminderRequest(String payload) {
  if (pushKind(payload) case final String kind) {
    return _pushRequest(kind, pushTapItem(payload));
  }
  if (reminderCircleId(payload) == null) return null;
  final TodayTaskKind? kind =
      payload.startsWith(doseReminderPayload) ||
          payload.startsWith(doseSnoozePayload)
      ? TodayTaskKind.medication
      : payload.startsWith(measurementReminderPayload) ||
            payload.startsWith(measurementSnoozePayload)
      ? TodayTaskKind.measurement
      : payload.startsWith(appointmentReminderPayload)
      ? TodayTaskKind.appointment
      : null;
  if (kind == null) return null;
  return ReminderRequest(kind, taskKey: tappedItemKey(payload));
}

ReminderRequest? _pushRequest(String kind, String? item) => switch (kind) {
  'dose_missed' ||
  'dose_snoozed' => ReminderRequest(TodayTaskKind.medication, taskKey: item),
  'measurement_missed' || 'measurement_snoozed' => ReminderRequest(
    TodayTaskKind.measurement,
    taskKey: item,
  ),
  'appointment_missed' => ReminderRequest(
    TodayTaskKind.appointment,
    taskKey: item,
  ),
  _ => null,
};
