import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/features/circles/domain/entities/circle_limit.dart';

import 'dart:async';

import 'package:app/core/navigation/routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/layout/content_switcher.dart';
import 'package:app/core/widgets/navigation/glass_capsule_button.dart';
import 'package:app/features/circles/presentation/cubit/inbox_cubit.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:app/features/home/presentation/widgets/circle_switcher_capsule.dart';
import 'package:app/features/home/presentation/widgets/home_add_sheet.dart';
import 'package:app/features/medications/presentation/widgets/today_medication_attention_section.dart';
import 'package:app/features/prayer_times/presentation/cubit/prayer_times_cubit.dart';
import 'package:app/features/shell/presentation/widgets/app_shell.dart';
import 'package:app/features/shell/presentation/widgets/app_top_bar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class HomeShellView extends StatelessWidget {
  const HomeShellView({
    super.key,
    required this.state,
    required this.navigationShell,
  });

  final HomeState state;
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final HomeCubit cubit = context.read<HomeCubit>();
    final bool ready = state.status == HomeStatus.ready;
    final CareCircleSummary? circle = state.selectedCircle;
    return AppShell(
      navigationShell: navigationShell,
      topBar: AppTopBar(
        displayName: state.data?.displayName,
        avatarCode: state.data?.avatarCode,
        onAccountClosed: () => _accountClosed(context),
        circles: HomeWidget(
          state: state,
          onSelected: cubit.selectCircle,
          onAddCircle: ready ? () => _addCircle(context) : null,
        ),
        needsReply: context.select<InboxCubit, int>(
          (InboxCubit inbox) => inbox.state.inbox.needsReply,
        ),
        onNotifications: ready ? () => _openNotifications(context) : null,
      ),
      onAdd: circle != null && circle.canRecord
          ? () => showHomeAddSheet(context, circle: circle)
          : null,
      body: HomeBody(
        state: state,
        tabs: navigationShell,
        onRetry: cubit.load,
        onCreateCircle: () => context.push(Routes.addCircle),
      ),
    );
  }

  // The photo the names and the city can change there
  void _accountClosed(BuildContext context) {
    unawaited(context.read<HomeCubit>().refresh());
    unawaited(context.read<PrayerTimesCubit>().reload());
  }

  void _addCircle(BuildContext context) {
    final int circles = state.data?.circles.length ?? 0;
    final int waiting = context.read<InboxCubit>().state.inbox.sent.length;
    if (CircleLimit.reached(circles, waiting)) {
      AppToast.show(context, 'circles.too_many_circles', kind: ToastKind.error);
      return;
    }
    unawaited(context.push(Routes.addCircle));
  }

  Future<void> _openNotifications(BuildContext context) async {
    final InboxCubit inbox = context.read<InboxCubit>();
    await context.push<void>(Routes.notifications);
    if (!inbox.isClosed) unawaited(inbox.load());
  }
}

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.state,
    required this.tabs,
    required this.onRetry,
    required this.onCreateCircle,
  });

  final HomeState state;
  final Widget tabs;
  final VoidCallback onRetry;
  final VoidCallback onCreateCircle;

  @override
  Widget build(BuildContext context) =>
      ContentSwitcher(stateKey: state.status, child: _content(context));

  Widget _content(BuildContext context) {
    switch (state.status) {
      case HomeStatus.loading:
        return const TodaySkeleton();
      case HomeStatus.failure:
        return HomeNotice(
          message: context.tr(state.messageKey ?? 'error.unknown'),
          actionLabel: context.tr('auth.retry'),
          onAction: onRetry,
        );
      case HomeStatus.ready:
        if (state.data!.circles.isEmpty) {
          return HomeNotice(
            message: context.tr('home.no_circles'),
            actionLabel: context.tr('home.create_circle'),
            onAction: onCreateCircle,
          );
        }
        return tabs;
      case HomeStatus.signIn:
      case HomeStatus.onboarding:
        return const SizedBox.shrink();
    }
  }
}

class HomeNotice extends StatelessWidget {
  const HomeNotice({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    ),
  );
}

class HomeWidget extends StatefulWidget {
  const HomeWidget({
    super.key,
    required this.state,
    required this.onSelected,
    this.onAddCircle,
  });

  final HomeState state;
  final ValueChanged<String> onSelected;

  final VoidCallback? onAddCircle;

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> {
  // While the menu is open the capsule is hidden: the menu's glass grew out of it
  bool _menuOpen = false;

  HomeState get state => widget.state;
  ValueChanged<String> get onSelected => widget.onSelected;
  VoidCallback? get onAddCircle => widget.onAddCircle;

  @override
  Widget build(BuildContext context) {
    final List<CareCircleSummary> circles =
        state.data?.circles ?? const <CareCircleSummary>[];
    if (circles.isEmpty) return AddCircleCapsule(onPressed: onAddCircle);
    final CareCircleSummary selected = selectedCircleOf(
      circles,
      state.selectedCircleId,
    );
    return Opacity(
      opacity: _menuOpen ? 0 : 1,
      child: CircleSwitcherCapsule(
        selected: selected,
        onPressed: () => chooseCircle(
          context,
          circles: circles,
          selected: selected,
          onSelected: onSelected,
          onAddCircle: onAddCircle,
          setMenuOpen: (open) => setState(() => _menuOpen = open),
          isMounted: () => mounted,
        ),
      ),
    );
  }
}

CareCircleSummary selectedCircleOf(
  List<CareCircleSummary> circles,
  String? selectedId,
) {
  CareCircleSummary selected = circles.first;
  for (final CareCircleSummary circle in circles) {
    if (circle.id == selectedId) selected = circle;
  }
  return selected;
}

class AddCircleCapsule extends StatelessWidget {
  const AddCircleCapsule({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (onPressed == null) return const SizedBox.shrink();
    final String add = context.tr('topbar.add_circle');
    return GlassCapsuleButton(
      label: add,
      semanticLabel: add,
      icon: ActionIcons.plus,
      onPressed: onPressed,
    );
  }
}
