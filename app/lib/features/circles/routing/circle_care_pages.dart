import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/circles/domain/usecases/share_emergency_card.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/presentation/cubit/emergency_card_cubit.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_edit_cubit.dart';
import 'package:app/features/circles/presentation/pages/emergency_card_screen.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

Widget medicalFileEditPage(GoRouterState state, Widget screen) {
  return BlocProvider(
    create: (context) {
      final MedicalFileEditCubit cubit = MedicalFileEditCubit(
        GetIt.I<MedicalFileUseCase>(),
        state.pathParameters['circleId']!,
      );
      final Object? file = state.extra;
      if (file is MedicalFile) {
        cubit.start(file);
      } else {
        cubit.load();
      }
      return cubit;
    },
    child: screen,
  );
}

Widget emergencyCardPage(String circleId, String closeTo) => BlocProvider(
  create: (context) => EmergencyCardCubit(
    GetIt.I<MedicalFileUseCase>(),
    GetIt.I<MedicationsUseCase>(),
    GetIt.I<ShareEmergencyCard>(),
    circleId,
  )..load(),
  child: EmergencyCardScreen(closeTo: closeTo),
);
