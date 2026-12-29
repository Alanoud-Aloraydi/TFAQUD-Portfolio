import 'dart:async';

import 'package:app/core/widgets/forms/permission_confirm.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/section_title.dart';
import 'package:app/core/widgets/layout/settings_icon_tile.dart';
import 'package:app/core/widgets/layout/toggle_row.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/reminders/presentation/widgets/notification_words.dart';
import 'package:app/features/reminders/presentation/widgets/notifications_tap.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationsCard extends StatefulWidget {
  const NotificationsCard({super.key});

  @override
  State<NotificationsCard> createState() => _NotificationsCardState();
}

class _NotificationsCardState extends State<NotificationsCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Read it again on the way back from Settings as the answer can change there
    _refresh();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  void _refresh() =>
      unawaited(context.read<RemindersCubit>().refreshPermission());

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SectionTitle(context.tr('account.notifications_title')),
      BlocBuilder<RemindersCubit, RemindersRead>(
        buildWhen: (before, after) =>
            before.allowed != after.allowed || before.onTime != after.onTime,
        builder: (BuildContext context, RemindersRead reminders) =>
            reminders.allowed == null
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SettingsCard(
                    children: <Widget>[
                      NotificationStateRow(allowed: reminders.allowed!),
                      if (reminders.allowed!.usable && !reminders.onTime)
                        const NotificationsOnTimeRow(),
                    ],
                  ),
                  NotificationNote(allowed: reminders.allowed!),
                ],
              ),
      ),
    ],
  );
}

class NotificationNote extends StatelessWidget {
  const NotificationNote({super.key, required this.allowed});

  final AppPermission allowed;

  @override
  Widget build(BuildContext context) {
    final String? problem = notificationProblemKey(allowed);
    if (problem != null) return PermissionDeniedRow(messageKey: problem);
    return InsetText.note(context.tr('account.notifications_hint'));
  }
}

class NotificationStateRow extends StatelessWidget {
  const NotificationStateRow({super.key, required this.allowed});

  final AppPermission allowed;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RemindersCubit, RemindersRead>(
        buildWhen: (before, after) => before.wanted != after.wanted,
        builder: (BuildContext context, RemindersRead reminders) => ToggleRow(
          label: context.tr('account.notifications_row'),
          hint: context.tr(
            notificationStateKey(allowed, wanted: reminders.wanted),
          ),
          value: allowed.usable && reminders.wanted,
          onChanged: (bool value) =>
              unawaited(tapNotifications(context, allowed, wanted: value)),
        ),
      );
}

class NotificationsOnTimeRow extends StatelessWidget {
  const NotificationsOnTimeRow({super.key});

  @override
  Widget build(BuildContext context) => ToggleRow(
    label: context.tr('reminders.on_time_row'),
    hint: context.tr('reminders.on_time_hint'),
    value: false,
    onChanged: (_) => unawaited(context.read<RemindersCubit>().allowOnTime()),
  );
}
