import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/features/calendar_sync/presentation/widgets/calendar_sync_choice.dart';

import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/core/widgets/forms/permission_confirm.dart';
import 'package:flutter/material.dart';

class CalendarSyncNotice extends StatelessWidget {
  const CalendarSyncNotice({super.key, required this.circleIds});

  final List<String> circleIds;

  @override
  Widget build(BuildContext context) => CalendarSyncChoice(
    circleIds: circleIds,
    builder: (context, choice) {
      final String? problem = choice == null ? null : calendarProblem(choice);
      return problem == null
          ? const SizedBox.shrink()
          : PermissionDeniedRow(messageKey: problem);
    },
  );
}

// Null while the calendar is off or fully allowed
String? calendarProblem(CalendarChoice choice) {
  if (!choice.chosen) return null;
  if (!choice.access.usable) return 'circle_overview.calendar_access_denied';
  return choice.access == AppPermission.partial
      ? 'circle_overview.calendar_access_partial'
      : null;
}
