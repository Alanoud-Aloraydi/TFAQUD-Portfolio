import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/presentation/widgets/ask_notifications.dart';
import 'package:app/core/widgets/feedback/leave_for_settings.dart';
import 'package:app/core/widgets/forms/permission_confirm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> tapNotifications(
  BuildContext context,
  AppPermission allowed, {
  required bool wanted,
}) async {
  if (notificationsNeedSettings(allowed)) {
    await leaveForSettings(
      context,
      'account.notifications_opening',
      failedKey: 'account.notifications_settings_failed',
    );
    return;
  }
  if (wanted &&
      !await confirmPermission(context, 'account.notifications_confirm')) {
    return;
  }
  if (!context.mounted) return;
  await context.read<RemindersCubit>().ask(allowed, wanted: wanted);
}
