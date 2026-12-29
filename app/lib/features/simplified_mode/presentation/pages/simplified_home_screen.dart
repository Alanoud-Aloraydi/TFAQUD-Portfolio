import 'package:app/features/simplified_mode/presentation/widgets/simplified_home_view.dart';
import 'package:app/features/simplified_mode/domain/entities/reminder_payload.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/features/reminders/presentation/cubit/notification_taps_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_state.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app/core/navigation/routes.dart';

class SimplifiedHomeScreen extends StatefulWidget {
  const SimplifiedHomeScreen({super.key});

  @override
  State<SimplifiedHomeScreen> createState() => _SimplifiedHomeScreenState();
}

class _SimplifiedHomeScreenState extends State<SimplifiedHomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The day may be read before this screen builds and fires no change
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final SimplifiedModeState state = context
          .read<SimplifiedModeCubit>()
          .state;
      context.read<NotificationTapsCubit>().setReady(state.day != null);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(context.read<SimplifiedModeCubit>().resumed());
    }
  }

  void _onDay(BuildContext context, SimplifiedModeState state) {
    context.read<NotificationTapsCubit>().setReady(state.day != null);
    final String? message = state.messageKey;
    if (message == null || state.status != SimplifiedModeStatus.ready) return;
    AppToast.show(context, message, kind: ToastKind.error);
    context.read<SimplifiedModeCubit>().messageShown();
  }

  void _onTap(BuildContext context, NotificationTap? tap) {
    if (tap is! TapToOpen) return;
    final ReminderRequest? request = reminderRequest(tap.payload);
    if (request == null) return;
    unawaited(context.push(Routes.simplifiedReminder, extra: request));
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<SimplifiedModeCubit, SimplifiedModeState>(
        listenWhen: (before, after) =>
            before.day != after.day || before.messageKey != after.messageKey,
        listener: _onDay,
      ),
      BlocListener<NotificationTapsCubit, NotificationTap?>(listener: _onTap),
    ],
    child: BlocBuilder<SimplifiedModeCubit, SimplifiedModeState>(
      builder: (context, state) => SimplifiedHomeView(state: state),
    ),
  );
}
