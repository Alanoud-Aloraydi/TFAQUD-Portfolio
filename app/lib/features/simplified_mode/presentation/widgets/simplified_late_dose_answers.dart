import 'dart:async';

import 'package:app/core/navigation/routes.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/reminders/presentation/widgets/notifications_tap.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_button.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_done_message.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_square_content.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_task_status.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SimplifiedLateDoseAnswers extends StatelessWidget {
  const SimplifiedLateDoseAnswers({
    super.key,
    required this.task,
    required this.saving,
  });

  final TodayTask task;

  final bool saving;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      SimplifiedButton(
        label: context.tr('simplified_mode.took_now'),
        icon: ActionIcons.check,
        tone: SimplifiedButtonTone.answer,
        onPressed: saving ? null : () => _take(context),
      ),
      const SizedBox(height: 12),
      SimplifiedButton(
        label: context.tr('simplified_mode.remind_later'),
        tone: SimplifiedButtonTone.later,
        onPressed: () => unawaited(openSimplifiedSnooze(context, task)),
      ),
      const SizedBox(height: 12),
      SimplifiedButton(
        label: context.tr('simplified_mode.not_taken'),
        tone: SimplifiedButtonTone.skip,
        onPressed: saving
            ? null
            : () => context.push(Routes.simplifiedSkip, extra: task),
      ),
    ],
  );

  Future<void> _take(BuildContext context) async {
    final SimplifiedModeCubit cubit = context.read<SimplifiedModeCubit>();
    final DateTime? takenAt = await cubit.takeDose(task.dose!);
    if (takenAt == null || !context.mounted) return;
    unawaited(
      context.push(
        Routes.simplifiedDone,
        extra: SimplifiedDoneMessage.doseTaken(task.dose!.name, takenAt),
      ),
    );
  }
}

class SimplifiedNotificationsSwitch extends StatelessWidget {
  const SimplifiedNotificationsSwitch({super.key, required this.allowed});

  final AppPermission allowed;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RemindersCubit, RemindersRead>(
        buildWhen: (before, after) => before.wanted != after.wanted,
        builder: (BuildContext context, RemindersRead reminders) =>
            SimplifiedSwitchRow(
              icon: NoticeIcons.bell,
              background: AppSettingsTileColors.doses,
              label: context.tr('account.notifications_row'),
              value: allowed.usable && reminders.wanted,
              onChanged: (bool value) =>
                  unawaited(tapNotifications(context, allowed, wanted: value)),
            ),
      );
}

class SimplifiedOnTimeSwitch extends StatelessWidget {
  const SimplifiedOnTimeSwitch({super.key});

  @override
  Widget build(BuildContext context) => SimplifiedSwitchRow(
    icon: NoticeIcons.bell,
    background: AppSettingsTileColors.doses,
    label: context.tr('reminders.on_time_row'),
    value: false,
    onChanged: (_) => unawaited(context.read<RemindersCubit>().allowOnTime()),
  );
}
