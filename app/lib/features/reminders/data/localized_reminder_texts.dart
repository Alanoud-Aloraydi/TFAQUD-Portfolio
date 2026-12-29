import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/care_voice.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_names.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/reminders/domain/entities/appointment_lead.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/features/reminders/domain/entities/reminder_texts.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:easy_localization/easy_localization.dart';

class LocalizedReminderTexts implements ReminderTexts {
  const LocalizedReminderTexts();

  @override
  String title(ReminderCircle circle, SnoozedTask task) => switch (task) {
    SnoozedTask.dose => 'reminders.dose_title'.tr(),
    SnoozedTask.measurement => switch (_viewer()) {
      null => 'reminders.measurement_title'.tr(),
      final String name => 'reminders.measurement_title_named'.tr(
        args: <String>[name],
      ),
    },
  };

  @override
  String body(ReminderCircle circle, SnoozedTask task, String subject) =>
      switch (task) {
        SnoozedTask.dose => _named('reminders.dose_call', circle, <String>[
          withArticle(subject),
        ]),
        SnoozedTask.measurement => _measurement(circle, subject),
      };

  String _measurement(ReminderCircle circle, String subject) {
    final String kind = switch (MeasurementKind.values.byName(subject)) {
      MeasurementKind.glucose => 'measurements.glucose'.tr(),
      MeasurementKind.bp => 'measurements.bp'.tr(),
    };
    final String? patient = CareVoice.patientOf(circle.id);
    return patient == null
        ? kind
        : 'reminders.measurement_body_for'.tr(args: <String>[kind, patient]);
  }

  @override
  String appointmentTitle(
    ReminderCircle circle,
    AppointmentLead lead,
    CareAppointment visit,
  ) => _named(
    switch (lead) {
      AppointmentLead.dayBefore => 'reminders.appointment_tomorrow',
      AppointmentLead.soon => 'reminders.appointment_soon',
      AppointmentLead.today => 'reminders.appointment_today',
    },
    circle,
    const <String>[],
    lead == AppointmentLead.soon
        ? afterMinutesText(visit.reminderLeadMinutes)
        : null,
  );

  @override
  String appointmentBody(CareAppointment visit) {
    final String place = visit.place?.trim() ?? '';
    final List<String> args = <String>[
      visitName(visit, (String key) => key.tr()),
      clockText(visit.time),
    ];
    return place.isEmpty
        ? 'reminders.appointment_body'.tr(args: args)
        : 'reminders.appointment_body_place'.tr(args: <String>[...args, place]);
  }

  @override
  String keepTitle() => 'reminders.keep_title'.tr();

  @override
  String keepBody() => 'reminders.keep_body'.tr();

  String? _viewer() {
    final String? name = CareVoice.viewerName?.trim();
    return name == null || name.isEmpty ? null : name;
  }

  // The viewer comes first and the patient after the words
  String _named(
    String key,
    ReminderCircle circle,
    List<String> args, [
    String? when,
  ]) {
    final String? name = _viewer();
    final String? patient = CareVoice.patientOf(circle.id);
    return '$key${name == null ? '' : '_named'}${patient == null ? '' : '_for'}'
        .tr(args: <String>[?name, ...args, ?patient, ?when]);
  }
}
