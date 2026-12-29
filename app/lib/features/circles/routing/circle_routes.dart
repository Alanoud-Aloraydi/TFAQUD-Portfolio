import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/navigation/medical_file_paths.dart';
import 'package:app/core/navigation/page_builders.dart';
import 'package:app/core/navigation/require_extra.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/presentation/cubit/create_circle_cubit.dart';
import 'package:app/features/circles/presentation/cubit/create_circle_state.dart';
import 'package:app/features/circles/presentation/cubit/inbox_cubit.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_cubit.dart';
import 'package:app/features/circles/presentation/cubit/request_reply_cubit.dart';
import 'package:app/features/circles/presentation/cubit/send_circle_request_cubit.dart';
import 'package:app/features/circles/presentation/pages/medical_file_edit_screen.dart';
import 'package:app/features/circles/presentation/pages/medical_file_screen.dart';
import 'package:app/features/circles/presentation/pages/notifications_screen.dart';
import 'package:app/features/circles/presentation/pages/patient_circle_basics_screen.dart';
import 'package:app/features/circles/presentation/pages/request_patient_screen.dart';
import 'package:app/features/circles/presentation/pages/request_reply_screen.dart';
import 'package:app/features/circles/routing/circle_care_pages.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

List<RouteBase> circleRoutes() => <RouteBase>[
  createCircleShell(
    flow: CircleFlow.self,
    routes: <RouteBase>[
      GoRoute(
        path: Routes.createSelfCircle,
        pageBuilder: iosPage(
          (context, state) => const SelfCircleBasicsScreen(),
        ),
      ),
    ],
  ),
  createCircleShell(
    flow: CircleFlow.patient,
    routes: <RouteBase>[
      GoRoute(
        path: Routes.createPatientCircle,
        pageBuilder: iosPage(
          (context, state) => const PatientCircleBasicsScreen(),
        ),
      ),
    ],
  ),
  ...circleRequestRoutes(),
  createCircleShell(
    flow: CircleFlow.approved,
    routes: <RouteBase>[
      GoRoute(
        path: Routes.completeRequest,
        redirect: requireExtra<ReceivedCircleRequest>(Routes.notifications),
        pageBuilder: iosPage(
          (context, state) => const ApprovedCircleBasicsScreen(),
        ),
      ),
    ],
  ),
  ...medicalFileRoutes(),
];

List<RouteBase> medicalFileRoutes() => <RouteBase>[
  GoRoute(
    path: MedicalFilePaths.medicalFilePath,
    pageBuilder: iosPage((context, state) {
      final String circleId = state.pathParameters['circleId']!;
      return BlocProvider(
        create: (context) => MedicalFileCubit(
          GetIt.I<MedicalFileUseCase>(),
          GetIt.I<CirclesUseCase>(),
          circleId,
        )..load(),
        child: MedicalFileScreen(circleId: circleId),
      );
    }),
  ),
  GoRoute(
    path: MedicalFilePaths.medicalFileEditPath,
    pageBuilder: iosPage(
      (context, state) =>
          medicalFileEditPage(state, const MedicalFileEditScreen()),
    ),
  ),
  GoRoute(
    path: MedicalFilePaths.emergencyCardPath,
    pageBuilder: iosPage(
      (context, state) =>
          emergencyCardPage(state.pathParameters['circleId']!, Routes.circle),
    ),
  ),
];

List<RouteBase> circleRequestRoutes() => <RouteBase>[
  GoRoute(
    path: Routes.requestPatient,
    pageBuilder: iosPage(
      (context, state) => BlocProvider(
        create: (context) =>
            SendCircleRequestCubit(GetIt.I<CircleRequestsUseCase>()),
        child: const RequestPatientScreen(),
      ),
    ),
  ),
  GoRoute(
    path: Routes.notifications,
    pageBuilder: iosModalPage(
      (context, state) => BlocProvider(
        create: (context) => InboxCubit(
          GetIt.I<CircleRequestsUseCase>(),
          GetIt.I<MyCirclesUseCase>(),
        )..load(),
        child: const NotificationsScreen(),
      ),
    ),
  ),
  GoRoute(
    path: Routes.replyRequest,
    redirect: requireExtra<ReceivedCircleRequest>(Routes.notifications),
    pageBuilder: iosPage(
      (context, state) => BlocProvider(
        create: (context) => RequestReplyCubit(
          GetIt.I<CircleRequestsUseCase>(),
          state.extra! as ReceivedCircleRequest,
        ),
        child: const RequestReplyScreen(),
      ),
    ),
  ),
];

ShellRoute createCircleShell({
  required CircleFlow flow,
  required List<RouteBase> routes,
}) {
  return ShellRoute(
    pageBuilder: iosShellPage(
      (context, state, child) => BlocProvider(
        create: (context) {
          final Object? extra = state.extra;
          return CreateCircleCubit(
            GetIt.I<CirclesUseCase>(),
            GetIt.I<CircleRequestsUseCase>(),
            GetIt.I<MyCirclesUseCase>(),
            flow: flow,
            request: extra is ReceivedCircleRequest ? extra : null,
          )..loadAccount();
        },
        child: BlocListener<CreateCircleCubit, CreateCircleState>(
          listenWhen: (before, after) =>
              after.sessionEnded && !before.sessionEnded,
          listener: (context, state) => context.go(Routes.auth),
          child: child,
        ),
      ),
    ),
    routes: routes,
  );
}
