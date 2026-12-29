import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/reminders/presentation/cubit/notification_taps_cubit.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/home/presentation/pages/record_screen.dart';
import 'package:app/features/home/presentation/pages/home_shell_screen.dart';
import 'package:app/core/widgets/layout/fading_branches.dart';
import 'package:app/core/navigation/page_builders.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/core/widgets/layout/pull_to_refresh.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_cubit.dart';
import 'package:app/features/circles/presentation/cubit/inbox_cubit.dart';
import 'package:app/features/home/presentation/pages/circle_tab_screen.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/pages/plan_screen.dart';
import 'package:app/features/home/presentation/pages/today_screen.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_readings_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_cubit.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/medications/presentation/cubit/medication_occurrences_cubit.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/prayer_times/presentation/cubit/prayer_times_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

StatefulShellRoute homeShell() => StatefulShellRoute(
  navigatorContainerBuilder: (context, navigationShell, children) =>
      FadingBranches(
        currentIndex: navigationShell.currentIndex,
        children: children,
      ),
  pageBuilder: iosShellRootPage(
    (context, state, navigationShell) => homeShellCubits(
      child: HomeShellScreen(navigationShell: navigationShell),
    ),
  ),
  branches: <StatefulShellBranch>[
    homeTabBranch(
      Routes.today,
      builder: (context, state) => const TodayScreen(),
    ),
    homeTabBranch(Routes.plan, builder: (context, state) => const PlanScreen()),
    homeTabBranch(
      Routes.record,
      builder: (context, state) => const RecordScreen(),
    ),
    homeTabBranch(
      Routes.circle,
      builder: (context, state) => const CircleTabScreen(),
    ),
  ],
);

StatefulShellBranch homeTabBranch(
  String path, {
  GoRouterWidgetBuilder? builder,
}) {
  final GoRouterWidgetBuilder page =
      builder ?? (context, state) => const SizedBox.expand();
  return StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: path,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          name: state.name ?? state.path,
          restorationId: state.pageKey.value,
          child: PullToRefresh(child: page(context, state)),
        ),
      ),
    ],
  );
}

Widget homeShellCubits({required Widget child}) => MultiBlocProvider(
  providers: [
    BlocProvider(
      create: (context) => HomeCubit(
        GetIt.I<MyCirclesUseCase>(),
        phone: GetIt.I<SignedInPhone>(),
        photos: GetIt.I<PhotoRepository>(),
        shownClock: GetIt.I<ShownCircleClock>(),
      )..load(),
    ),
    BlocProvider(
      create: (context) => NotificationTapsCubit(GetIt.I<DoseReminders>()),
    ),
    BlocProvider(
      create: (context) => InboxCubit(
        GetIt.I<CircleRequestsUseCase>(),
        GetIt.I<MyCirclesUseCase>(),
        followCircleChanges: true,
      )..load(),
    ),
    BlocProvider(
      create: (context) => MedicationsCubit(GetIt.I<MedicationsUseCase>()),
    ),
    BlocProvider(
      create: (context) => MedicationOccurrencesCubit(
        GetIt.I<MedicationsUseCase>(),
        photoChanges: GetIt.I<PhotoRepository>().changes,
      ),
    ),
    BlocProvider(
      create: (context) =>
          MeasurementPlansCubit(GetIt.I<MeasurementsUseCase>()),
    ),
    BlocProvider(
      create: (context) => MeasurementTasksCubit(
        GetIt.I<MeasurementsUseCase>(),
        GetIt.I<PhotoRepository>().changes,
      ),
    ),
    BlocProvider(
      create: (context) => MeasurementReadingsCubit(
        GetIt.I<MeasurementsUseCase>(),
        GetIt.I<PhotoRepository>().changes,
      ),
    ),
    BlocProvider(
      create: (context) => AppointmentsCubit(GetIt.I<AppointmentsUseCase>()),
    ),
    BlocProvider(
      create: (context) => PrayerTimesCubit(GetIt.I<PrayerTimesUseCase>()),
    ),
  ],
  child: child,
);
