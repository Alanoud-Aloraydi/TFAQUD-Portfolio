import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/widgets/layout/refresh_scope.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/circles/presentation/cubit/circle_overview_cubit.dart';
import 'package:app/features/circles/presentation/widgets/circle_content.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:app/features/home/presentation/widgets/record_export_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CircleTabScreen extends StatelessWidget {
  const CircleTabScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeCubit, HomeState>(
    builder: (BuildContext context, HomeState state) {
      final CareCircleSummary? circle = state.selectedCircle;
      if (circle == null) return const SizedBox.shrink();
      return BlocProvider(
        key: ValueKey<String>(circle.id),
        create: (_) => CircleOverviewCubit(
          context.read<CirclesUseCase>(),
          circle.id,
          medicalFiles: context.read<MedicalFileUseCase>(),
          myCircles: context.read<MyCirclesUseCase>(),
          photoChanges: Listenable.merge(<Listenable?>[
            context.read<PhotoCache>().changes,
            RefreshScope.pullsOf(context),
          ]),
        )..load(),
        child: CircleContent(
          circle: circle,
          onExport: () => showRecordExportSheet(context, circleId: circle.id),
          onLeft: () => context.read<HomeCubit>().refresh(),
        ),
      );
    },
  );
}
