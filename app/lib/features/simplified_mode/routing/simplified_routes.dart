import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_settings.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_home_screen.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/reminders/presentation/cubit/notification_taps_cubit.dart';
import 'package:app/features/account/routing/account_routes.dart';
import 'package:app/core/navigation/medical_file_paths.dart';
import 'package:app/core/navigation/page_builders.dart';
import 'package:app/core/navigation/require_extra.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_cubit.dart';
import 'package:app/features/circles/presentation/pages/medical_file_edit_screen.dart';
import 'package:app/features/circles/routing/circle_care_pages.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/simplified_mode/domain/entities/reminder_payload.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_mode_use_case.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_measurement_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_settings_cubit.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_account_screen.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_name_screen.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_measure_screen.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_medical_file_screen.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_reminder_screen.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_schedule_screen.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_skip_screen.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_done_message.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_home_focus.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_text_size_tile.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

ShellRoute simplifiedShell() {
  return ShellRoute(
    pageBuilder: iosShellPage(
      (context, state, child) => simplifiedShellCubits(child: child),
    ),
    routes: <RouteBase>[
      GoRoute(
        path: Routes.simplifiedMode,
        pageBuilder: iosPage(
          (context, state) => BlocProvider(
            create: (context) =>
                NotificationTapsCubit(GetIt.I<DoseReminders>()),
            child: const SimplifiedHomeScreen(),
          ),
        ),
      ),
      GoRoute(
        path: Routes.simplifiedSchedule,
        pageBuilder: iosPage(
          (context, state) => const SimplifiedScheduleScreen(),
        ),
      ),
      ...simplifiedTaskRoutes(),
      GoRoute(
        path: Routes.simplifiedMeasurePath,
        pageBuilder: iosPage(
          (context, state) => BlocProvider(
            create: (context) => SimplifiedMeasurementCubit(
              GetIt.I<SimplifiedModeUseCase>(),
              state.pathParameters['circleId']!,
              task: state.extra is MeasurementOccurrence
                  ? state.extra! as MeasurementOccurrence
                  : null,
            )..load(),
            child: const SimplifiedMeasureScreen(),
          ),
        ),
      ),
      GoRoute(
        path: Routes.simplifiedAccount,
        pageBuilder: iosPage(
          (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (context) => loadedAccountCubit()),
              BlocProvider(
                create: (context) => AuthCubit(GetIt.I<AuthUseCase>()),
              ),
            ],
            child: const SimplifiedAccountScreen(),
          ),
        ),
      ),
      GoRoute(
        path: Routes.simplifiedAccountName,
        pageBuilder: iosPage(
          (context, state) => BlocProvider(
            create: (context) => loadedAccountCubit(),
            child: const SimplifiedNameScreen(),
          ),
        ),
      ),
      ...simplifiedCareRoutes(),
    ],
  );
}

List<RouteBase> simplifiedTaskRoutes() => <RouteBase>[
  GoRoute(
    path: Routes.simplifiedReminder,
    redirect: requireExtra<ReminderRequest>(Routes.simplifiedMode),
    pageBuilder: iosModalPage(
      (context, state) =>
          SimplifiedReminderScreen(request: state.extra! as ReminderRequest),
    ),
  ),
  GoRoute(
    path: Routes.simplifiedSnooze,
    redirect: requireExtra<TodayTask>(Routes.simplifiedMode),
    pageBuilder: iosPage(
      (context, state) =>
          SimplifiedSnoozeScreen(task: state.extra! as TodayTask),
    ),
  ),
  GoRoute(
    path: Routes.simplifiedSkip,
    redirect: requireExtra<TodayTask>(Routes.simplifiedMode),
    pageBuilder: iosPage(
      (context, state) => SimplifiedSkipScreen(task: state.extra! as TodayTask),
    ),
  ),
  GoRoute(
    path: Routes.simplifiedDone,
    redirect: requireExtra<SimplifiedDoneMessage>(Routes.simplifiedMode),
    pageBuilder: iosPage(
      (context, state) =>
          SimplifiedDoneScreen(message: state.extra! as SimplifiedDoneMessage),
    ),
  ),
];

List<RouteBase> simplifiedCareRoutes() => <RouteBase>[
  GoRoute(
    path: MedicalFilePaths.simplifiedEmergencyCardPath,
    pageBuilder: iosPage(
      (context, state) => SimplifiedDetailScale(
        child: emergencyCardPage(
          state.pathParameters['circleId']!,
          Routes.simplifiedMode,
        ),
      ),
    ),
  ),
  GoRoute(
    path: MedicalFilePaths.simplifiedMedicalFilePath,
    pageBuilder: iosPage((context, state) {
      final String circleId = state.pathParameters['circleId']!;
      return BlocProvider(
        create: (context) => MedicalFileCubit(
          GetIt.I<MedicalFileUseCase>(),
          GetIt.I<CirclesUseCase>(),
          circleId,
        )..load(),
        child: SimplifiedMedicalFileScreen(circleId: circleId),
      );
    }),
  ),
  GoRoute(
    path: MedicalFilePaths.simplifiedMedicalFileEditPath,
    pageBuilder: iosPage(
      (context, state) => medicalFileEditPage(
        state,
        SimplifiedDetailScale(
          child: MedicalFileEditScreen(
            savedTo: null,
            closeTo: Routes.simplifiedMedicalFile(
              state.pathParameters['circleId']!,
            ),
          ),
        ),
      ),
    ),
  ),
];

Widget simplifiedShellCubits({required Widget child}) => MultiBlocProvider(
  providers: [
    BlocProvider(
      create: (context) => SimplifiedModeCubit(
        GetIt.I<SimplifiedModeUseCase>(),
        phone: GetIt.I<SignedInPhone>(),
        photos: GetIt.I<PhotoRepository>(),
        shownClock: GetIt.I<ShownCircleClock>(),
      )..load(),
    ),
    BlocProvider(
      create: (context) =>
          SimplifiedSettingsCubit(GetIt.I<SimplifiedSettings>())..load(),
    ),
  ],
  child: SimplifiedTextScale(child: child),
);
