import 'package:app/core/navigation/routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/forms/choice_card.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/features/circles/presentation/cubit/inbox_cubit.dart';
import 'package:app/features/circles/presentation/cubit/inbox_state.dart';
import 'package:app/features/circles/presentation/widgets/pending_invites_section.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key, this.addingCircle = false});

  final bool addingCircle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: BlocBuilder<OnboardingCubit, OnboardingState>(
            builder: (BuildContext context, OnboardingState state) {
              return Column(
                children: <Widget>[
                  Expanded(
                    child: StartContent(
                      state: state,
                      addingCircle: addingCircle,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  StartActions(state: state, addingCircle: addingCircle),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class StartActions extends StatelessWidget {
  const StartActions({
    super.key,
    required this.state,
    required this.addingCircle,
  });

  final OnboardingState state;

  final bool addingCircle;

  void _continue(BuildContext context) {
    if (state.careTarget == CareTarget.self) {
      context.push(Routes.createSelfCircle);
    } else if (state.patientUsesApp == true) {
      context.push(Routes.requestPatient);
    } else {
      context.push(Routes.createPatientCircle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        PillButton(
          label: context.tr('common.continue'),
          onPressed: state.canContinueStart ? () => _continue(context) : null,
        ),
        if (!addingCircle)
          TextButton(
            onPressed: () => context.go(Routes.today),
            child: Text(
              context.tr('onboarding.skip'),
              style: text.labelLarge?.copyWith(
                color: context.tokens.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class StartContent extends StatelessWidget {
  const StartContent({
    super.key,
    required this.state,
    required this.addingCircle,
  });

  final OnboardingState state;

  final bool addingCircle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StepHeader(
            step: addingCircle ? null : 2,
            totalSteps: addingCircle ? null : 2,
            title: context.tr('onboarding.start_title'),
            onBack: context.canPop() ? () => context.pop() : null,
          ),
          if (!addingCircle) const StartInvites(),
          const SizedBox(height: AppSpacing.lg),
          StartChoices(state: state),
        ],
      ),
    );
  }
}

class StartInvites extends StatelessWidget {
  const StartInvites({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InboxCubit, InboxState>(
      builder: (BuildContext context, InboxState inboxState) {
        if (inboxState.status != InboxStatus.ready ||
            inboxState.inbox.needsReply == 0) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          // Capped so many pending invitations do not push the choice out of reach
          child: PendingInvitesSection(
            cubit: context.read<InboxCubit>(),
            state: inboxState,
            maxItems: 2,
            onAccepted: () => context.go(Routes.today),
          ),
        );
      },
    );
  }
}

class StartChoices extends StatelessWidget {
  const StartChoices({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChoiceCard(
          icon: CareIcons.heart,
          title: context.tr('onboarding.self_title'),
          hint: context.tr('onboarding.self_hint'),
          selected: state.careTarget == CareTarget.self,
          onTap: () => cubit.selectCareTarget(CareTarget.self),
        ),
        const SizedBox(height: AppSpacing.md),
        ChoiceCard(
          icon: PeopleIcons.users,
          title: context.tr('onboarding.other_title'),
          hint: context.tr('onboarding.other_hint'),
          selected: state.careTarget == CareTarget.other,
          onTap: () => cubit.selectCareTarget(CareTarget.other),
        ),
        AnimatedSize(
          duration: AppMotion.formScroll,
          alignment: Alignment.topCenter,
          child: state.careTarget == CareTarget.other
              ? PatientQuestion(state: state)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class PatientQuestion extends StatelessWidget {
  const PatientQuestion({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.inset),
            child: Text(
              context.tr('onboarding.patient_question'),
              style: text.titleSmall?.copyWith(
                color: context.tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.labelGap),
          ChoiceCard(
            icon: PeopleIcons.users,
            title: context.tr('onboarding.patient_uses_title'),
            hint: context.tr('onboarding.patient_uses_hint'),
            selected: state.patientUsesApp == true,
            onTap: () => cubit.selectPatientUsesApp(usesApp: true),
          ),
          const SizedBox(height: AppSpacing.md),
          ChoiceCard(
            icon: PeopleIcons.user,
            title: context.tr('onboarding.patient_no_title'),
            hint: context.tr('onboarding.patient_no_hint'),
            selected: state.patientUsesApp == false,
            onTap: () => cubit.selectPatientUsesApp(usesApp: false),
          ),
        ],
      ),
    );
  }
}
