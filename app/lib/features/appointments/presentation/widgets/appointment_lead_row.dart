import 'dart:async';

import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/widgets/layout/inset_row.dart';
import 'package:app/core/widgets/pickers/minutes_sheet.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_group.dart';
import 'package:app/features/appointments/domain/entities/appointment_reminder_lead.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class AppointmentLeadRow extends StatelessWidget {
  const AppointmentLeadRow({
    super.key,
    required this.minutes,
    required this.time,
    required this.onChanged,
  });

  final int minutes;
  final TimeOfDay time;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => InsetRow(
    label: context.tr('appointments.remind_before'),
    value: appointmentLeadText(context, minutes),
    showChevron: true,
    onTap: () => unawaited(_pick(context)),
  );

  Future<void> _pick(BuildContext context) async {
    final int? chosen = await showMinutesSheet(
      context,
      title: context.tr('appointments.remind_before'),
      minutes: minutes,
      min: minAppointmentLead,
      max: maxAppointmentLead,
      headline: (int lead) => appointmentLeadText(context, lead),
      subline: (int lead) => context.tr(
        'reminders.snooze_at',
        args: <String>[
          timeOfDayText(
            TimeOfDay.fromDateTime(
              DateTime(
                2000,
                1,
                1,
                time.hour,
                time.minute,
              ).subtract(Duration(minutes: lead)),
            ),
          ),
        ],
      ),
    );
    if (chosen != null) onChanged(chosen);
  }
}

String appointmentLeadText(BuildContext context, int minutes) => context.tr(
  'appointments.lead_before',
  args: <String>[durationWords(context, minutes)],
);

enum AppointmentRecordFilter {
  all,
  upcoming,
  previous;

  bool keeps({required bool isUpcoming}) => switch (this) {
    all => true,
    AppointmentRecordFilter.upcoming => isUpcoming,
    previous => !isUpcoming,
  };

  List<CareAppointment> pick(List<CareAppointment> all, DateTime now) =>
      <CareAppointment>[
        for (final CareAppointment item in all)
          if (keeps(isUpcoming: isUpcomingAppointment(item, now))) item,
      ]..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  String get labelKey => 'appointments.filters.$name';
}
