import 'package:app/core/utils/overdue_window.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';

enum AppointmentOutcome {
  scheduled,
  completed,
  cancelled,
  missed;

  String get labelKey => 'appointments.status.$name';
}

extension AppointmentOutcomes on CareAppointment {
  List<AppointmentOutcome> outcomesAt(DateTime now) => !scheduledAt.isAfter(now)
      ? const <AppointmentOutcome>[
          AppointmentOutcome.completed,
          AppointmentOutcome.cancelled,
          AppointmentOutcome.missed,
        ]
      : status == AppointmentStatus.cancelled
      ? const <AppointmentOutcome>[
          AppointmentOutcome.scheduled,
          AppointmentOutcome.cancelled,
        ]
      : const <AppointmentOutcome>[];

  AppointmentOutcome? outcomeOn(DateTime now, DateTime today) =>
      switch (status) {
        AppointmentStatus.completed => AppointmentOutcome.completed,
        AppointmentStatus.cancelled => AppointmentOutcome.cancelled,
        AppointmentStatus.scheduled when isMissedOn(today) =>
          AppointmentOutcome.missed,
        AppointmentStatus.scheduled when scheduledAt.isAfter(now) =>
          AppointmentOutcome.scheduled,
        AppointmentStatus.scheduled => null,
      };

  bool get outcomeLocked =>
      status == AppointmentStatus.completed && visitFilled;
}

/// Mirrors the server's ATTEND_EARLY
const Duration attendEarly = Duration(hours: 1);

/// Mirrors the server's ATTEND_DAYS_AFTER
extension AppointmentAttendWindow on CareAppointment {
  DateTime get attendOpensAt => scheduledAt.subtract(attendEarly);

  bool canAttendAt(DateTime now, DateTime today) =>
      status == AppointmentStatus.scheduled &&
      !attendOpensAt.isAfter(now) &&
      !isMissedOn(today);

  bool get isOpen => status == AppointmentStatus.scheduled && !markedMissed;

  bool isMissedOn(DateTime today) =>
      status == AppointmentStatus.scheduled &&
      (markedMissed || scheduleDay(scheduledOn).isBefore(overdueStart(today)));

  bool overtakenAt(DateTime now, Iterable<DateTime> taskTimes) => taskTimes.any(
    (DateTime time) => time.isAfter(scheduledAt) && !time.isAfter(now),
  );
}
