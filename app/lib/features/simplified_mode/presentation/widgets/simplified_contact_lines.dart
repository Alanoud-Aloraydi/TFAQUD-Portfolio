import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/presentation/widgets/medical_texts.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

class SimplifiedContactLines extends StatelessWidget {
  const SimplifiedContactLines({super.key, required this.contact});

  final EmergencyContact contact;

  static String _verified(BuildContext context, EmergencyContact contact) =>
      context.tr(
        contact.verified
            ? 'circles.contact_verified'
            : 'circles.contact_unverified',
      );

  static List<String> of(BuildContext context, EmergencyContact contact) =>
      <String>[
        contact.name,
        MedicalTexts.relation(context, contact),
        MedicalTexts.phone(contact),
        _verified(context, contact),
      ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(contact.name, style: SimplifiedStyle.head(SimplifiedStyle.body)),
      Text(
        MedicalTexts.relation(context, contact),
        style: SimplifiedStyle.text(SimplifiedStyle.caption),
      ),
      // A number reads left to right inside Arabic text
      Text(
        MedicalTexts.phone(contact),
        textDirection: TextDirection.ltr,
        style: SimplifiedStyle.text(SimplifiedStyle.caption),
      ),
      Text(
        _verified(context, contact),
        style: SimplifiedStyle.text(SimplifiedStyle.caption),
      ),
    ],
  );
}

String simplifiedTime(BuildContext context, String time) {
  final List<String> parts = time.split(':');
  final int hour = int.parse(parts[0]);
  final String minute = parts[1].padLeft(2, '0');
  final String period = context.tr(
    hour < 12 ? 'simplified_mode.am' : 'simplified_mode.pm',
  );
  return '${hour % 12 == 0 ? 12 : hour % 12}:$minute $period';
}

String simplifiedClockAt(BuildContext context, DateTime at) {
  final DateTime wall = PatientClockScope.of(context).wallTime(at);
  return simplifiedTime(
    context,
    '${wall.hour}:${wall.minute.toString().padLeft(2, '0')}',
  );
}

String simplifiedToday(BuildContext context, DateTime now) {
  final DateTime day = PatientClockScope.of(context).today(now);
  final parts = calendarParts(context, day);
  return context.tr(
    'simplified_mode.today_date',
    args: <String>[
      context.tr('common.weekdays.${day.weekday}'),
      '${parts.day}',
      parts.month,
    ],
  );
}

String simplifiedUntil(BuildContext context, DateTime at, DateTime now) {
  final DateTime wall = PatientClockScope.of(context).wallTime(now);
  final int minutes = at.difference(wall).inMinutes;
  if (minutes <= 0) return context.tr('simplified_mode.now');
  return afterDuration(context, minutes);
}
