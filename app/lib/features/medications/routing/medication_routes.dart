import 'package:app/core/navigation/care_item_routes.dart';
import 'package:app/core/navigation/page_builders.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/medications/presentation/pages/medication_details_screen.dart';
import 'package:app/features/medications/presentation/pages/medication_form_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

GoRoute medicationNewRoute() => GoRoute(
  path: CareItemRoutes.medicationNewPath,
  pageBuilder: iosModalPage((context, state) {
    final String circleId = state.pathParameters['circleId']!;
    return BlocProvider(
      create: (context) =>
          MedicationsCubit(GetIt.I<MedicationsUseCase>())..bind(circleId),
      child: MedicationFormScreen(circleId: circleId),
    );
  }),
);

List<RouteBase> medicationPlanRoutes() => <RouteBase>[
  GoRoute(
    path: CareItemRoutes.medicationDetailsPath,
    pageBuilder: iosPage((context, state) {
      final String circleId = state.pathParameters['circleId']!;
      final String planId = state.pathParameters['planId']!;
      return BlocProvider(
        create: (context) =>
            MedicationsCubit(GetIt.I<MedicationsUseCase>())
              ..loadPlan(circleId, planId),
        child: MedicationDetailsScreen(
          circleId: circleId,
          planId: planId,
          // Without the manage flag the page is read-only and the server still checks
          canManage: state.extra == true,
        ),
      );
    }),
  ),
  GoRoute(
    path: CareItemRoutes.medicationEditPath,
    pageBuilder: iosModalPage((context, state) {
      final String circleId = state.pathParameters['circleId']!;
      final String planId = state.pathParameters['planId']!;
      return BlocProvider(
        create: (context) =>
            MedicationsCubit(GetIt.I<MedicationsUseCase>())
              ..loadPlan(circleId, planId),
        child: MedicationFormScreen(circleId: circleId, planId: planId),
      );
    }),
  ),
];
