import 'dart:async';

import 'package:app/core/navigation/routes.dart';
import 'package:app/core/constants/name_limits.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/text_limits.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/overlays/app_alert.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:app/features/onboarding/presentation/widgets/profile_step_fields.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ProfileStepScreen extends StatefulWidget {
  const ProfileStepScreen({super.key, this.name});

  /// The name Google or Apple gave
  final PersonName? name;

  @override
  State<ProfileStepScreen> createState() => _ProfileStepScreenState();
}

class _ProfileStepScreenState extends State<ProfileStepScreen> {
  final TextEditingController first = TextEditingController();
  final TextEditingController last = TextEditingController();
  final TextEditingController display = TextEditingController();

  final TextEditingController username = TextEditingController();
  final TextEditingController phone = TextEditingController();

  bool _displayEdited = false;

  @override
  void initState() {
    super.initState();
    final PersonName? name = widget.name;
    if (name == null) return;
    first.text = limitCodePoints(name.first, NameLimits.name);
    last.text = limitCodePoints(name.last, NameLimits.name);
    onFirstNameChanged(first.text);
    context.read<OnboardingCubit>().lastNameChanged(last.text);
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    display.dispose();
    username.dispose();
    phone.dispose();
    super.dispose();
  }

  void onFirstNameChanged(String value) {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    cubit.firstNameChanged(value);
    if (!_displayEdited) {
      // Text set by code bypasses the field limit so it is cut here in code points as the server counts
      final String shown = limitCodePoints(value, NameLimits.displayName);
      display.text = shown;
      cubit.displayNameChanged(shown);
    }
  }

  void onDisplayNameChanged(String value) {
    _displayEdited = true;
    context.read<OnboardingCubit>().displayNameChanged(value);
  }

  Future<void> continueToStart() async {
    final bool saved = await context.read<OnboardingCubit>().saveProfile();
    if (!saved || !mounted) return;
    AppToast.show(context, 'toast.profile_saved');
    unawaited(context.push(Routes.onboardingStart));
  }

  Future<void> confirmBack() async {
    final bool? leave = await showAppAlert<bool>(
      context,
      title: context.tr('onboarding.back_title'),
      message: context.tr('onboarding.back_message'),
      actions: <AppAlertAction<bool>>[
        AppAlertAction<bool>(label: context.tr('common.cancel'), value: false),
        AppAlertAction<bool>(
          label: context.tr('common.back'),
          value: true,
          primary: true,
        ),
      ],
    );
    if (leave == true && mounted) {
      unawaited(context.read<AuthCubit>().signOut());
    }
  }

  void signedOut(BuildContext context, AuthState state) {
    if (state is AuthErrorState) {
      AppToast.show(context, state.messageKey, kind: ToastKind.error);
      return;
    }
    if (state is AuthSignedOutState) context.go(Routes.auth);
  }

  void sessionEnded(BuildContext context, OnboardingState state) =>
      context.go(Routes.auth);

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(listener: signedOut),
        BlocListener<OnboardingCubit, OnboardingState>(
          listenWhen: (previous, current) =>
              current.sessionEnded && !previous.sessionEnded,
          listener: sessionEnded,
        ),
      ],
      child: ProfileStepPage(
        first: first,
        last: last,
        display: display,
        username: username,
        phone: phone,
        onFirstNameChanged: onFirstNameChanged,
        onDisplayNameChanged: onDisplayNameChanged,
        onBack: confirmBack,
        onContinue: continueToStart,
      ),
    );
  }
}

class ProfileStepPage extends StatelessWidget {
  const ProfileStepPage({
    super.key,
    required this.first,
    required this.last,
    required this.display,
    required this.username,
    required this.phone,
    required this.onFirstNameChanged,
    required this.onDisplayNameChanged,
    required this.onBack,
    required this.onContinue,
  });

  final TextEditingController first;
  final TextEditingController last;
  final TextEditingController display;
  final TextEditingController username;
  final TextEditingController phone;
  final ValueChanged<String> onFirstNameChanged;
  final ValueChanged<String> onDisplayNameChanged;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: BlocBuilder<OnboardingCubit, OnboardingState>(
            // The text fields keep their own text so only a change in what is shown rebuilds the page
            buildWhen: profileShownChanged,
            builder: (BuildContext context, OnboardingState state) {
              return ProfileStepBody(
                state: state,
                first: first,
                last: last,
                display: display,
                username: username,
                phone: phone,
                onFirstNameChanged: onFirstNameChanged,
                onDisplayNameChanged: onDisplayNameChanged,
                onBack: onBack,
                onContinue: onContinue,
              );
            },
          ),
        ),
      ),
    );
  }
}

bool profileShownChanged(OnboardingState previous, OnboardingState current) {
  bool blank(String value) => value.trim().isEmpty;
  return previous.showErrors != current.showErrors ||
      previous.status != current.status ||
      previous.errorKey != current.errorKey ||
      previous.birthDate != current.birthDate ||
      previous.city != current.city ||
      previous.usernameValid != current.usernameValid ||
      previous.phoneValid != current.phoneValid ||
      blank(previous.firstName) != blank(current.firstName) ||
      blank(previous.lastName) != blank(current.lastName) ||
      blank(previous.displayName) != blank(current.displayName);
}

class ProfileStepBody extends StatelessWidget {
  const ProfileStepBody({
    super.key,
    required this.state,
    required this.first,
    required this.last,
    required this.display,
    required this.username,
    required this.phone,
    required this.onFirstNameChanged,
    required this.onDisplayNameChanged,
    required this.onBack,
    required this.onContinue,
  });

  final OnboardingState state;
  final TextEditingController first;
  final TextEditingController last;
  final TextEditingController display;
  final TextEditingController username;
  final TextEditingController phone;
  final ValueChanged<String> onFirstNameChanged;
  final ValueChanged<String> onDisplayNameChanged;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ProfileStepFields(
              state: state,
              first: first,
              last: last,
              display: display,
              username: username,
              phone: phone,
              onFirstNameChanged: onFirstNameChanged,
              onDisplayNameChanged: onDisplayNameChanged,
              onBack: onBack,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PillButton(
          label: context.tr('common.continue'),
          isLoading: state.status == OnboardingStatus.saving,
          onPressed: onContinue,
        ),
      ],
    );
  }
}
