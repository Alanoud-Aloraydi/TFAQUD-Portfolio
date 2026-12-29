import 'package:app/features/simplified_mode/presentation/widgets/simplified_contact_lines.dart';
import 'package:app/core/utils/account_ids.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_texts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

typedef SimplifiedDone = ({
  DateTime at,
  String? accountId,
  String? name,
  String? avatarCode,
});

SimplifiedDone? simplifiedDone(TodayTask task) =>
    switch ((task.dose?.record, task.measurement?.record, task.appointment)) {
      (final dose?, _, _) => (
        at: dose.recordedAt,
        accountId: dose.recordedByAccountId,
        name: dose.recordedByName,
        avatarCode: dose.recordedByAvatarCode,
      ),
      (_, final reading?, _) => (
        at: reading.recordedAt,
        accountId: reading.recordedByAccountId,
        name: reading.recordedByName,
        avatarCode: reading.recordedByAvatarCode,
      ),
      (_, _, final visit?) when visit.status == AppointmentStatus.completed => (
        at: visit.updatedAt,
        accountId: visit.updatedBy?.id,
        name: visit.updatedBy?.name ?? visit.updatedByName,
        avatarCode: visit.updatedBy?.avatarCode,
      ),
      _ => null,
    };

String simplifiedDoneAt(BuildContext context, SimplifiedDone? done) =>
    done == null
    ? context.tr('simplified_mode.status.done')
    : context.tr(
        'simplified_mode.status.done_at',
        args: <String>[simplifiedClockAt(context, done.at)],
      );

String? simplifiedDoneBy(
  BuildContext context,
  SimplifiedDone? done,
  SimplifiedDay day,
) {
  if (done == null) return null;
  final String name = done.name?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return sameAccount(done.accountId, day.accountId)
      ? context.tr('simplified_mode.status.you')
      : null;
}

String simplifiedAppointmentLead(
  BuildContext context,
  CareAppointment visit,
  DateTime today,
) {
  final DateTime on = scheduleDay(visit.scheduledOn);
  return context.tr(
    on.isBefore(today)
        ? 'simplified_mode.appointment_was'
        : on == today
        ? 'simplified_mode.appointment_today'
        : on == addDays(today, 1)
        ? 'simplified_mode.appointment_tomorrow'
        : 'simplified_mode.appointment_coming',
  );
}
