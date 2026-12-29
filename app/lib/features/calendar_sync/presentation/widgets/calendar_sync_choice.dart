import 'package:app/core/widgets/forms/permission_confirm.dart';
import 'package:app/core/widgets/feedback/leave_for_settings.dart';
import 'package:app/features/reminders/domain/entities/app_permission.dart';

import 'dart:async';

import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/features/calendar_sync/presentation/cubit/calendar_sync_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Builds with the calendar choice of circles and null while it is read
class CalendarSyncChoice extends StatefulWidget {
  const CalendarSyncChoice({
    super.key,
    required this.circleIds,
    required this.builder,
  });

  final List<String> circleIds;
  final Widget Function(BuildContext context, CalendarChoice? choice) builder;

  @override
  State<CalendarSyncChoice> createState() => _CalendarSyncChoiceState();
}

class _CalendarSyncChoiceState extends State<CalendarSyncChoice> {
  late final CalendarSyncCubit _cubit = CalendarSyncCubit(
    context.read<CalendarChoices>(),
    widget.circleIds,
  );
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Read again on the way back from Settings where the answer changes
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_cubit.load()));
    unawaited(_cubit.load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider<CalendarSyncCubit>.value(
    value: _cubit,
    child: BlocBuilder<CalendarSyncCubit, CalendarChoice?>(
      builder: widget.builder,
    ),
  );
}

Future<void> switchCalendarSync(
  BuildContext context, {
  required bool on,
}) async {
  final CalendarSyncCubit cubit = context.read<CalendarSyncCubit>();
  if (cubit.state?.access == AppPermission.denied) {
    return leaveForSettings(
      context,
      'circle_overview.calendar_opening',
      failedKey: 'circle_overview.open_settings_failed',
    );
  }
  if (!on) return cubit.turnOff();
  return cubit.turnOn(
    () => confirmPermission(context, 'circle_overview.calendar_sync_confirm'),
  );
}
