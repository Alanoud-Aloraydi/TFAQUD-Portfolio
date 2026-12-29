import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

String appointmentTitle(BuildContext context, CareAppointment value) =>
    value.kind == AppointmentKind.other
    ? value.otherKind ?? context.tr('appointments.kinds.other')
    : context.tr('appointments.kinds.${value.kind.name}');

String appointmentCompanionNames(BuildContext context, CareAppointment value) =>
    value.companions.isEmpty
    ? context.tr('appointments.no_companion')
    : value.companions
          .map((companion) => companion.name)
          .join(context.tr('appointments.companion_separator'));

String appointmentCompanionLine(BuildContext context, CareAppointment value) =>
    value.companions.isEmpty
    ? context.tr('appointments.no_companion')
    : context.tr(
        'appointments.companion_name',
        args: [appointmentCompanionNames(context, value)],
      );

String appointmentDate(BuildContext context, DateTime date) =>
    '${context.tr('common.weekdays.${date.weekday}')} '
    '${calendarDate(context, date, year: false)}';
