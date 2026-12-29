import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/layout/content_switcher.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_edit_cubit.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_edit_state.dart';
import 'package:app/features/circles/presentation/widgets/medical_file_edit_form.dart';
import 'package:app/features/circles/presentation/widgets/medical_file_edit_skeleton.dart';
import 'package:app/features/circles/presentation/widgets/medical_file_skeleton.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class MedicalFileEditScreen extends StatelessWidget {
  const MedicalFileEditScreen({
    super.key,
    this.savedTo = Routes.circle,
    this.closeTo,
  });

  final String? savedTo;

  final String? closeTo;

  @override
  Widget build(BuildContext context) {
    final MedicalFileEditCubit cubit = context.read<MedicalFileEditCubit>();
    final String fileRoute = closeTo ?? Routes.medicalFile(cubit.circleId);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: BlocConsumer<MedicalFileEditCubit, MedicalFileEditState>(
            listenWhen: (
              MedicalFileEditState before,
              MedicalFileEditState after,
            ) => after.sessionEnded && !before.sessionEnded,
            listener: (BuildContext context, MedicalFileEditState state) =>
                context.go(Routes.auth),
            builder: (BuildContext context, MedicalFileEditState state) =>
                MedicalFileEditPage(
                  state: state,
                  savedTo: savedTo,
                  fileRoute: fileRoute,
                ),
          ),
        ),
      ),
    );
  }
}

class MedicalFileEditPage extends StatelessWidget {
  const MedicalFileEditPage({
    super.key,
    required this.state,
    required this.savedTo,
    required this.fileRoute,
  });

  final MedicalFileEditState state;

  final String? savedTo;

  final String fileRoute;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StepHeader(
          title: context.tr('circles.file_edit_title'),
          onBack: context.canPop()
              ? () => context.pop()
              : () => context.go(fileRoute),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: ContentSwitcher(
            stateKey: state.status,
            child: MedicalFileEditContent(
              state: state,
              savedTo: savedTo,
              fileRoute: fileRoute,
            ),
          ),
        ),
      ],
    );
  }
}

class MedicalFileEditContent extends StatelessWidget {
  const MedicalFileEditContent({
    super.key,
    required this.state,
    required this.savedTo,
    required this.fileRoute,
  });

  final MedicalFileEditState state;

  final String? savedTo;

  final String fileRoute;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case MedicalFileEditStatus.loading:
        return const MedicalFileEditSkeleton();
      case MedicalFileEditStatus.failure:
        return MedicalFileFailure(
          messageKey: state.messageKey,
          onRetry: context.read<MedicalFileEditCubit>().load,
        );
      case MedicalFileEditStatus.ready:
        return MedicalFileEditForm(
          state: state,
          savedTo: savedTo,
          fileRoute: fileRoute,
        );
    }
  }
}
