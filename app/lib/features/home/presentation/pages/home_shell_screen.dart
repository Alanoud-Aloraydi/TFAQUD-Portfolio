import 'package:app/features/home/domain/entities/tap_target.dart';

import 'dart:async';

import 'package:app/core/navigation/routes.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/feedback/tap_focus.dart';
import 'package:app/core/widgets/layout/refresh_scope.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/presentation/cubit/inbox_cubit.dart';
import 'package:app/features/home/presentation/cubit/clinical_data_loader.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:app/features/home/presentation/widgets/home_shell_view.dart';
import 'package:app/features/reminders/domain/entities/notification_taps.dart';
import 'package:app/features/reminders/presentation/cubit/notification_taps_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen>
    with WidgetsBindingObserver {
  late final ClinicalDataLoader _clinical = ClinicalDataLoader(
    medications: context.read(),
    measurementPlans: context.read(),
    appointments: context.read(),
    measurementTasks: context.read(),
    measurementReadings: context.read(),
    occurrences: context.read(),
    prayers: context.read(),
  );

  HomeCubit get _home => context.read<HomeCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant HomeShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _clinical.tabChanged(
      oldWidget.navigationShell.currentIndex,
      widget.navigationShell.currentIndex,
      _home.state.selectedCircle,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clinical.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() {
    final CareCircleSummary? circle = _home.state.selectedCircle;
    return Future.wait(<Future<void>>[
      _home.renew(),
      context.read<InboxCubit>().load(),
      if (circle != null) _clinical.reload(circle),
    ]);
  }

  void _onHome(BuildContext context, HomeState state) {
    final bool ready = state.status == HomeStatus.ready;
    context.read<NotificationTapsCubit>().setReady(ready);
    if (state.status == HomeStatus.signIn) return context.go(Routes.auth);
    if (state.status == HomeStatus.onboarding) {
      return context.go(Routes.onboarding);
    }
    if (!ready) return;
    final String? message = state.messageKey;
    if (message != null) {
      AppToast.show(context, message, kind: ToastKind.error);
    }
    final CareCircleSummary? circle = state.selectedCircle;
    if (circle != null) _clinical.show(circle);
  }

  void _onTap(BuildContext context, NotificationTap? tap) {
    switch (tap) {
      case TapToOpen(:final String payload):
        _open(context, payload);
      case TapSnoozed():
        AppToast.showText(
          ScaffoldMessenger.of(context),
          context.tr(
            'reminders.snoozed',
            args: <String>[
              afterDuration(context, notificationSnooze.inMinutes),
            ],
          ),
        );
      case null:
    }
  }

  void _open(BuildContext context, String payload) {
    final TapTarget target = tapTarget(payload);
    TapFocus.instance.show(target.item);
    if (target.bell) {
      unawaited(context.push(Routes.notifications));
      return;
    }
    final String? circleId = target.circleId;
    if (circleId != null) unawaited(_home.selectCircle(circleId));
    context.go(Routes.today);
  }

  @override
  Widget build(BuildContext context) => RefreshScope(
    onRefresh: _refresh,
    child: MultiBlocListener(
      listeners: [
        BlocListener<HomeCubit, HomeState>(listener: _onHome),
        BlocListener<NotificationTapsCubit, NotificationTap?>(listener: _onTap),
      ],
      child: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) => HomeShellView(
          state: state,
          navigationShell: widget.navigationShell,
        ),
      ),
    ),
  );
}
