import 'package:app/core/reminders/shared_snooze.dart';

import 'dart:async';

import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/theme/components/task_button_role.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/buttons/task_button.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/snoozes/domain/entities/snooze_limit.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/snoozes/presentation/cubit/snoozes_cubit.dart';
import 'package:app/features/snoozes/presentation/widgets/remind_later_check.dart';
import 'package:app/features/snoozes/presentation/widgets/snooze_sheet.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SnoozeTaskButton extends StatelessWidget {
  const SnoozeTaskButton({
    super.key,
    required this.task,
    required this.shared,
    required this.limit,
  });

  final SnoozableTask task;

  final SharedSnooze? shared;

  // Asked on the tap since the room left shrinks with time
  final Duration Function() limit;

  @override
  Widget build(BuildContext context) {
    final SharedSnooze? waiting = _waiting(PatientClockScope.of(context));
    return BlocSelector<SnoozesCubit, Map<String, TaskSnooze>, DateTime?>(
      selector: (Map<String, TaskSnooze> snoozes) => snoozes[task.key]?.at,
      builder: (BuildContext context, DateTime? at) => TaskButton(
        role: TaskButtonRole.later,
        icon: snoozeButtonIcon(at, waiting),
        label: snoozeButtonLabel(context, at, waiting),
        onPressed: () => unawaited(_snooze(context)),
      ),
    );
  }

  SharedSnooze? _waiting(PatientClock clock) => switch (shared) {
    final SharedSnooze item
        when clock.wallTime(item.remindAt).isAfter(clock.now()) =>
      item,
    _ => null,
  };

  Future<void> _snooze(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (!await mayRemindLater(context) || !context.mounted) return;
    final Duration room = limit();
    if (room.inMinutes < snoozeStepMinutes) {
      AppToast.showText(messenger, context.tr('reminders.snooze_none'));
      return;
    }
    final int? minutes = await showSnoozeSheet(
      context,
      limit: room,
      clock: PatientClockScope.of(context),
    );
    if (minutes == null || !context.mounted) return;
    final bool done = await context.read<SnoozesCubit>().snooze(
      task,
      Duration(minutes: minutes),
    );
    if (!context.mounted) return;
    sayRemindLater(
      messenger,
      context,
      done: done,
      snoozed: context.tr(
        'reminders.snoozed',
        args: <String>[afterDuration(context, minutes)],
      ),
    );
  }
}

String snoozeButtonLabel(
  BuildContext context,
  DateTime? at,
  SharedSnooze? shared,
) {
  String clock(DateTime moment) =>
      wallTimeText(PatientClockScope.of(context).wallTime(moment));
  if (at != null) {
    return context.tr('reminders.snoozed', args: <String>[clock(at)]);
  }
  if (shared == null) return context.tr('reminders.snooze');
  final String? name = shared.byName;
  return name == null
      ? context.tr(
          'reminders.snoozed_shared',
          args: <String>[clock(shared.remindAt)],
        )
      : context.tr(
          'reminders.snoozed_by',
          args: <String>[clock(shared.remindAt), name],
        );
}

IconData snoozeButtonIcon(DateTime? at, SharedSnooze? shared) =>
    at == null && shared == null
    ? CupertinoIcons.bell
    : CupertinoIcons.bell_fill;
