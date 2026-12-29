import 'dart:async';

import 'package:app/features/reminders/domain/entities/app_permission.dart';
import 'package:app/features/reminders/presentation/widgets/notification_words.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_account_legal.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_late_dose_answers.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_weather.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SimplifiedNotificationsCard extends StatefulWidget {
  const SimplifiedNotificationsCard({super.key});

  @override
  State<SimplifiedNotificationsCard> createState() => _NotificationsCardState();
}

class _NotificationsCardState extends State<SimplifiedNotificationsCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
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
  Widget build(BuildContext context) =>
      BlocBuilder<RemindersCubit, RemindersRead>(
        buildWhen: (before, after) =>
            before.allowed != after.allowed || before.onTime != after.onTime,
        builder: (BuildContext context, RemindersRead reminders) =>
            reminders.allowed == null
            ? const SizedBox.shrink()
            : _state(reminders.allowed!, onTime: reminders.onTime),
      );

  Widget _state(AppPermission allowed, {required bool onTime}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SimplifiedCard(
        padding: const EdgeInsets.symmetric(horizontal: SimplifiedStyle.pad),
        child: SimplifiedNotificationsSwitch(allowed: allowed),
      ),
      if (allowed.usable && !onTime) ...<Widget>[
        const SizedBox(height: SimplifiedStyle.gap),
        const SimplifiedCard(
          padding: EdgeInsets.symmetric(horizontal: SimplifiedStyle.pad),
          child: SimplifiedOnTimeSwitch(),
        ),
      ],
      SimplifiedNotificationsNote(allowed: allowed),
    ],
  );
}

class SimplifiedNotificationsNote extends StatelessWidget {
  const SimplifiedNotificationsNote({super.key, required this.allowed});

  final AppPermission allowed;

  @override
  Widget build(BuildContext context) {
    final String? problem = notificationProblemKey(allowed);
    if (problem != null) {
      return SimplifiedPermissionDenied(messageKey: problem);
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: 8,
        start: SimplifiedStyle.pad,
        end: SimplifiedStyle.pad,
      ),
      child: Text(
        context.tr('account.notifications_hint'),
        style: SimplifiedStyle.text(SimplifiedStyle.caption),
      ),
    );
  }
}
