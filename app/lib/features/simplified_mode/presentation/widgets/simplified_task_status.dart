import 'package:app/core/navigation/routes.dart';
import 'package:app/features/snoozes/presentation/widgets/remind_later_check.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_done.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

String simplifiedTaskStatus(
  BuildContext context,
  TodayTask task,
  SimplifiedDay day,
  DateTime now,
) {
  if (task.status == TodayTaskStatus.done) return _doneBy(context, task, day);
  if (task.status != TodayTaskStatus.late) {
    return context.tr('simplified_mode.status.${task.status.name}');
  }
  final String lateText = simplifiedLate(context, task);
  if (task.kind == TodayTaskKind.appointment) return lateText;
  final DateTime wall = PatientClockScope.of(context).wallTime(now);
  final int minutes = wall.difference(task.scheduledAt).inMinutes;
  if (minutes < 1) return lateText;
  return context.tr(
    'simplified_mode.status.late_by',
    args: <String>[durationWords(context, minutes)],
  );
}

String simplifiedLate(BuildContext context, TodayTask task) => context.tr(
  task.kind == TodayTaskKind.appointment
      ? 'today_dashboard.status.appointment_waiting'
      : 'simplified_mode.status.late',
);

String _doneBy(BuildContext context, TodayTask task, SimplifiedDay day) {
  final SimplifiedDone? done = simplifiedDone(task);
  final String at = simplifiedDoneAt(context, done);
  final String? by = simplifiedDoneBy(context, done, day);
  return by == null ? at : '$at، $by';
}

Future<void> openSimplifiedSnooze(
  BuildContext context,
  TodayTask task, {
  bool replace = false,
}) async {
  if (!await mayRemindLater(context) || !context.mounted) return;
  if (replace) {
    context.pushReplacement(Routes.simplifiedSnooze, extra: task);
  } else {
    await context.push(Routes.simplifiedSnooze, extra: task);
  }
}
