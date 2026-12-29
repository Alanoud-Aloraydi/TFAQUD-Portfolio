import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/care_voice.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_names.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:easy_localization/easy_localization.dart';

class CalendarEventTexts {
  const CalendarEventTexts({
    required this.dose,
    required this.doseNote,
    required this.measurement,
    required this.appointment,
    required this.appointmentNote,
  });

  final String Function(String circleId, String medicine) dose;

  final String Function() doseNote;

  final String Function(String circleId, MeasurementKind kind) measurement;

  final String Function(String circleId, CareAppointment visit) appointment;

  final String Function(CareAppointment visit) appointmentNote;
}

final CalendarEventTexts calendarEventTexts = CalendarEventTexts(
  dose: (String circleId, String medicine) {
    final String? patient = CareVoice.patientOf(circleId);
    return patient == null
        ? 'reminders.dose_call'.tr(args: <String>[withArticle(medicine)])
        : 'reminders.dose_call_for'.tr(
            args: <String>[withArticle(medicine), patient],
          );
  },
  doseNote: () => 'reminders.dose_title'.tr(),
  measurement: (String circleId, MeasurementKind kind) {
    final String name = switch (kind) {
      MeasurementKind.glucose => 'measurements.glucose'.tr(),
      MeasurementKind.bp => 'measurements.bp'.tr(),
    };
    final String? patient = CareVoice.patientOf(circleId);
    return 'reminders.calendar_measurement'.tr(
      args: <String>[
        if (patient == null)
          name
        else
          'reminders.measurement_body_for'.tr(args: <String>[name, patient]),
      ],
    );
  },
  appointment: (String circleId, CareAppointment visit) {
    final String? patient = CareVoice.patientOf(circleId);
    final String clinic = visitName(visit, (String key) => key.tr());
    return patient == null
        ? 'reminders.calendar_appointment'.tr(args: <String>[clinic])
        : 'reminders.calendar_appointment_for'.tr(
            args: <String>[patient, clinic],
          );
  },
  appointmentNote: (CareAppointment visit) {
    final String place = visit.place?.trim() ?? '';
    final List<String> args = <String>[
      visitName(visit, (String key) => key.tr()),
      clockText(visit.time),
      if (place.isNotEmpty) place,
    ];
    return (place.isEmpty
            ? 'reminders.appointment_body'
            : 'reminders.appointment_body_place')
        .tr(args: args);
  },
);
