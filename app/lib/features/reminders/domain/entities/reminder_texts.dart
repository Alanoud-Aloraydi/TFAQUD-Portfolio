import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/reminders/domain/entities/appointment_lead.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';

abstract interface class ReminderTexts {
  String title(ReminderCircle circle, SnoozedTask task);

  String body(ReminderCircle circle, SnoozedTask task, String subject);

  String appointmentTitle(
    ReminderCircle circle,
    AppointmentLead lead,
    CareAppointment visit,
  );

  String appointmentBody(CareAppointment visit);

  String keepTitle();

  String keepBody();
}
