import 'package:app/core/constants/name_limits.dart';
import 'package:app/core/errors/invalid_birth_date_failure.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/arabic_digits.dart';
import 'package:app/core/widgets/feedback/error_toast.dart';
import 'package:app/core/widgets/forms/birth_date_city_fields.dart';
import 'package:app/core/widgets/forms/field_with_error.dart';
import 'package:app/core/widgets/forms/labeled_text_field.dart';
import 'package:app/core/widgets/forms/phone_field.dart';
import 'package:app/core/widgets/forms/username_field.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:app/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileStepFields extends StatelessWidget {
  const ProfileStepFields({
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
  });

  final OnboardingState state;
  final TextEditingController first;
  final TextEditingController last;
  final TextEditingController display;
  final ValueChanged<String> onFirstNameChanged;
  final TextEditingController username;
  final TextEditingController phone;
  final ValueChanged<String> onDisplayNameChanged;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ProfileStepHeader(onBack: onBack),
        const SizedBox(height: AppSpacing.xl),
        ProfileNameFields(
          state: state,
          first: first,
          last: last,
          display: display,
          onFirstNameChanged: onFirstNameChanged,
          onDisplayNameChanged: onDisplayNameChanged,
        ),
        const SizedBox(height: AppSpacing.xl),
        ProfileReachFields(state: state, username: username, phone: phone),
        const SizedBox(height: AppSpacing.xl),
        ProfileBirthCity(state: state),
      ],
    );
  }
}

class ProfileStepHeader extends StatelessWidget {
  const ProfileStepHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return StepHeader(
      step: 1,
      totalSteps: 2,
      title: context.tr('onboarding.name_title'),
      subtitle: context.tr('onboarding.name_subtitle'),
      onBack: onBack,
    );
  }
}

class ProfileNameFields extends StatelessWidget {
  const ProfileNameFields({
    super.key,
    required this.state,
    required this.first,
    required this.last,
    required this.display,
    required this.onFirstNameChanged,
    required this.onDisplayNameChanged,
  });

  final OnboardingState state;
  final TextEditingController first;
  final TextEditingController last;
  final TextEditingController display;
  final ValueChanged<String> onFirstNameChanged;
  final ValueChanged<String> onDisplayNameChanged;

  @override
  Widget build(BuildContext context) {
    String? missing(String value) => state.showErrors && value.trim().isEmpty
        ? context.tr('common.field_required')
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LabeledTextField(
          label: context.tr('onboarding.first_name'),
          controller: first,
          maxLength: NameLimits.name,
          autofocus: true,
          onChanged: onFirstNameChanged,
          errorText: missing(state.firstName),
        ),
        const SizedBox(height: AppSpacing.lg),
        LabeledTextField(
          label: context.tr('onboarding.last_name'),
          controller: last,
          maxLength: NameLimits.name,
          onChanged: context.read<OnboardingCubit>().lastNameChanged,
          errorText: missing(state.lastName),
        ),
        const SizedBox(height: AppSpacing.lg),
        LabeledTextField(
          label: context.tr('onboarding.display_name'),
          controller: display,
          maxLength: NameLimits.displayName,
          onChanged: onDisplayNameChanged,
          helperText: context.tr('onboarding.display_name_hint'),
          errorText: missing(state.displayName),
        ),
      ],
    );
  }
}

/// How the family finds and calls the person
class ProfileReachFields extends StatelessWidget {
  const ProfileReachFields({
    super.key,
    required this.state,
    required this.username,
    required this.phone,
  });

  final OnboardingState state;
  final TextEditingController username;
  final TextEditingController phone;

  @override
  Widget build(BuildContext context) {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        UsernameField(
          controller: username,
          onChanged: cubit.usernameChanged,
          error: state.showErrors && !state.usernameValid
              ? context.tr('account.username_invalid')
              : fieldError(context, state.errorKey, _taken),
        ),
        const SizedBox(height: AppSpacing.lg),
        PhoneField(
          controller: phone,
          label: context.tr('account.phone_optional'),
          autofocus: false,
          showError: state.showErrors && !state.phoneValid,
          onChanged: (String text) =>
              cubit.phoneChanged(ArabicDigits.digitsOnly(text)),
        ),
        const SizedBox(height: AppSpacing.labelGap),
        InsetText.note(context.tr('account.phone_help')),
      ],
    );
  }
}

const String _taken = 'account.username_taken';

class ProfileBirthCity extends StatelessWidget {
  const ProfileBirthCity({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final OnboardingCubit cubit = context.read<OnboardingCubit>();
    final String? birthError = isBirthDateError(state.errorKey)
        ? context.tr(state.errorKey!)
        : null;
    return ErrorToast(
      errorKey: birthError == null && state.errorKey != _taken
          ? state.errorKey
          : null,
      child: BirthDateCityFields(
        birthDate: state.birthDate,
        city: state.city,
        onBirthDate: cubit.birthDateChanged,
        onCity: cubit.cityChanged,
        showErrors: state.showErrors,
        birthDateError: birthError,
      ),
    );
  }
}
