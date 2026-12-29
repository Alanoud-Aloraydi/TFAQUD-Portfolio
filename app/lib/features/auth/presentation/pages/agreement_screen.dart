import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/feedback/inline_error.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/core/widgets/legal/legal_links_note.dart';
import 'package:app/features/auth/presentation/cubit/agreement_cubit.dart';
import 'package:app/features/auth/presentation/start_route.dart';
import 'package:app/features/auth/presentation/widgets/login_form.dart';
import 'package:app/features/auth/presentation/widgets/sign_out_row.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asks for the consent health data needs before any of it is saved
class AgreementScreen extends StatelessWidget {
  const AgreementScreen({super.key});

  @override
  Widget build(BuildContext context) => SignInStepFrame(
    child: BlocConsumer<AgreementCubit, AgreementState>(
      listenWhen: (AgreementState before, AgreementState after) =>
          after.result != null,
      listener: (BuildContext context, AgreementState state) =>
          goSignedIn(context, state.result!),
      builder: (BuildContext context, AgreementState state) => SignInStepColumn(
        form: AgreementText(errorKey: state.errorKey),
        button: Column(
          children: <Widget>[
            const LegalLinksNote(),
            const SizedBox(height: AppSpacing.sm),
            PillButton(
              label: context.tr('agreement.agree'),
              isLoading: state.sending || state.result != null,
              onPressed: context.read<AgreementCubit>().agree,
            ),
            const SignOutRow(inCard: false),
          ],
        ),
      ),
    ),
  );
}

class AgreementText extends StatelessWidget {
  const AgreementText({super.key, this.errorKey});

  final String? errorKey;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      StepHeader(
        title: context.tr('agreement.title'),
        subtitle: context.tr('agreement.subtitle'),
      ),
      const SizedBox(height: AppSpacing.xl),
      for (final String point in <String>['saved', 'seen', 'deleted'])
        AgreementPoint(text: context.tr('agreement.$point')),
      if (errorKey != null) InlineError(messageKey: errorKey!),
    ],
  );
}

class AgreementPoint extends StatelessWidget {
  const AgreementPoint({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Icon(
          ActionIcons.check,
          size: AppSizes.iconSmall,
          color: AppSemanticColors.statusSuccess,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    ),
  );
}
