import 'package:app/core/navigation/care_item_routes.dart';
import 'package:app/core/navigation/page_builders.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_cubit.dart';
import 'package:app/features/measurements/presentation/pages/measurement_plan_form_screen.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_ranges_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

List<RouteBase> measurementRoutes() => <RouteBase>[
  GoRoute(
    path: CareItemRoutes.measurementNewPath,
    pageBuilder: iosModalPage((context, state) {
      final circleId = state.pathParameters['circleId']!;
      return planFormCubits(
        circleId,
        MeasurementPlanFormScreen(circleId: circleId),
      );
    }),
  ),
  GoRoute(
    path: CareItemRoutes.measurementEditPath,
    pageBuilder: iosModalPage((context, state) {
      final circleId = state.pathParameters['circleId']!;
      return planFormCubits(
        circleId,
        MeasurementPlanFormScreen(
          circleId: circleId,
          planId: state.pathParameters['planId']!,
        ),
      );
    }),
  ),
];

Widget planFormCubits(String circleId, Widget child) => MultiBlocProvider(
  providers: [
    BlocProvider(
      create: (_) =>
          MeasurementPlansCubit(GetIt.I<MeasurementsUseCase>())..load(circleId),
    ),
    BlocProvider(
      create: (_) =>
          MeasurementRangesCubit(GetIt.I<MeasurementsUseCase>())
            ..load(circleId),
    ),
  ],
  child: child,
);
