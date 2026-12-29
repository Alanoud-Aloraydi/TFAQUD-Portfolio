import 'package:app/features/snoozes/presentation/cubit/snoozes_cubit.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/forms/permission_confirm.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<bool> mayRemindLater(BuildContext context) async {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  final String off = context.tr('reminders.snooze_off');
  final SnoozesCubit snoozes = context.read<SnoozesCubit>();
  if (await snoozes.canRemindLater()) {
    if (await snoozes.offerOnTime() &&
        context.mounted &&
        await confirmPermission(context, 'reminders.on_time')) {
      await snoozes.allowOnTime();
    }
    return true;
  }
  if (messenger != null) {
    AppToast.showText(messenger, off, kind: ToastKind.error);
  }
  return false;
}

void sayRemindLater(
  ScaffoldMessengerState messenger,
  BuildContext context, {
  required bool done,
  required String snoozed,
}) => AppToast.showText(
  messenger,
  done ? snoozed : context.tr('reminders.snooze_off'),
  kind: done ? ToastKind.success : ToastKind.error,
);
