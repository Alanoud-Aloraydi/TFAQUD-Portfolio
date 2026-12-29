import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/navigation/care_item_routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/components/task_button_role.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/core/widgets/buttons/task_button.dart';
import 'package:app/core/widgets/task_viewer_scope.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/entities/appointment_outcome.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_attend_button.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_form_bar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

Widget? appointmentTodayActions(
  BuildContext context, {
  required CareAppointment value,
  required DateTime now,
  required String? circleId,
  required bool canManage,
}) {
  final DateTime today = scheduleDay(now);
  if (circleId == null || value.status != AppointmentStatus.scheduled) {
    return null;
  }
  if (value.isMissedOn(today)) return null;
  final bool went =
      value.canAttendAt(now, today) &&
      (TaskViewerScope.of(context)?.goesWith(value.companionIds) ?? false);
  if (!went && !canManage) return null;
  return TaskButtonGrid(
    answer: went
        ? AppointmentAttendButton(value: value, circleId: circleId)
        : null,
    choices: <Widget>[
      if (canManage) ...<Widget>[
        TaskButton(
          role: TaskButtonRole.later,
          icon: ActionIcons.pencil,
          label: context.tr('appointments.edit'),
          onPressed: () => context.push<bool>(
            CareItemRoutes.editAppointment(circleId, value.id),
          ),
        ),
        TaskButton(
          role: TaskButtonRole.skip,
          icon: CupertinoIcons.xmark_circle,
          label: context.tr('appointments.cancel_appointment'),
          onPressed: () => changeAppointmentStatus(
            context,
            circleId,
            value,
            AppointmentStatus.cancelled,
          ),
        ),
      ],
    ],
  );
}
