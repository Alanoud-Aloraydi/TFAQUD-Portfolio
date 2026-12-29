import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/appointment_lead.dart';
import 'package:app/features/reminders/domain/entities/reminder_texts.dart';
import 'package:app/features/reminders/domain/usecases/planned_measurements.dart';
import 'package:app/features/reminders/domain/entities/reminder_limits.dart';
import 'package:app/features/reminders/domain/entities/reminder_payload_parts.dart';
import 'package:app/features/reminders/domain/usecases/reminder_permission.dart';
import 'package:app/features/reminders/domain/entities/reminder_payloads.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';

List<PlannedReminder> plannedAppointments(
  List<(ReminderCircle, CareAppointment)> appointments,
  ReminderTexts texts,
  bool Function(DateTime at) inWindow,
) => <PlannedReminder>[
  for (final (ReminderCircle circle, CareAppointment visit) in appointments)
    if (visit.status == AppointmentStatus.scheduled)
      for (final (AppointmentLead lead, Duration before)
          in <(AppointmentLead, Duration)>[
            (AppointmentLead.dayBefore, const Duration(days: 1)),
            (AppointmentLead.soon, visit.reminderLead),
          ])
        if (inWindow(
          circle.clock.momentOf(visit.scheduledOn, visit.time).subtract(before),
        ))
          PlannedReminder(
            at: circle.clock
                .momentOf(visit.scheduledOn, visit.time)
                .subtract(before),
            circle: circle,
            title: texts.appointmentTitle(circle, lead, visit),
            body: texts.appointmentBody(visit),
            prefix: appointmentReminderPayload,
            appointmentId: visit.id,
          ),
  for (final (ReminderCircle circle, CareAppointment visit) in appointments)
    if (visit.status == AppointmentStatus.scheduled)
      if (appointmentAnnouncedAt(circle.clock, visit) case final DateTime at
          when inWindow(at))
        PlannedReminder(
          at: at,
          circle: circle,
          title: texts.appointmentTitle(
            circle,
            announcedLead(circle.clock, visit, at),
            visit,
          ),
          body: texts.appointmentBody(visit),
          prefix: appointmentReminderPayload,
          appointmentId: visit.id,
        ),
];

List<ScheduledNotification> numberedReminders(
  List<PlannedReminder> kept,
  ReminderTexts texts,
) => <ScheduledNotification>[
  for (int i = 0; i < kept.length; i++)
    ScheduledNotification(
      id: reminderIdBase + i,
      at: kept[i].at,
      title: kept[i].title,
      body: kept[i].body,
      payload: kept[i].snoozable
          ? payloadWithText(
              kept[i].payloadHead,
              kept[i].title,
              kept[i].body,
              snoozeKey: kept[i].snoozeKey,
              subject: kept[i].subject,
            )
          : kept[i].payloadHead,
      thread: kept[i].circle.id,
      snoozable: kept[i].snoozable,
    ),
  if (kept.isNotEmpty)
    ScheduledNotification(
      id: reminderIdBase + maxDoseReminders,
      at: kept.last.at.add(const Duration(minutes: 1)),
      title: texts.keepTitle(),
      body: texts.keepBody(),
      payload: keepRemindersPayload,
    ),
];
