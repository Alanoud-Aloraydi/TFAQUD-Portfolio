import 'dart:async';

import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/layout/settings_icon_tile.dart';
import 'package:app/core/widgets/layout/toggle_row.dart';
import 'package:app/features/calendar_sync/presentation/widgets/calendar_sync_choice.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

class CalendarSyncHint extends StatelessWidget {
  const CalendarSyncHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpacing.sm,
        start: AppSpacing.inset,
        end: AppSpacing.inset,
      ),
      child: Text(
        context.tr('circle_overview.calendar_sync_hint'),
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.tokens.textSecondary),
      ),
    );
  }
}

class CalendarSyncCircleList extends StatelessWidget {
  const CalendarSyncCircleList({super.key, required this.circles});

  final List<CalendarSyncCircle> circles;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      children: <Widget>[
        for (final CalendarSyncCircle circle in circles)
          CalendarSyncCircleRow(
            key: ValueKey<String>(circle.id),
            circleId: circle.id,
            name: circle.name,
            leading: circle.leading,
          ),
      ],
    );
  }
}

class CalendarSyncCircleRow extends StatelessWidget {
  const CalendarSyncCircleRow({
    super.key,
    required this.circleId,
    required this.name,
    this.leading,
  });

  final String circleId;
  final String name;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => CalendarSyncChoice(
    circleIds: <String>[circleId],
    builder: (context, choice) => ToggleRow(
      label: name,
      leading: leading,
      value: choice?.chosen ?? false,
      onChanged: (bool value) =>
          unawaited(switchCalendarSync(context, on: value)),
    ),
  );
}

typedef CalendarSyncCircle = ({String id, String name, Widget? leading});
