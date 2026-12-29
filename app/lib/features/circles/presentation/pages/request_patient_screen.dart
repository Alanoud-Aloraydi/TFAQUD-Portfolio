import 'package:app/core/navigation/routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/feedback/error_toast.dart';
import 'package:app/core/widgets/forms/choice_card.dart';
import 'package:app/core/widgets/forms/login_field.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:app/core/widgets/layout/step_header.dart';
import 'package:app/core/constants/circle_app_mode.dart';
import 'package:app/features/circles/presentation/cubit/send_circle_request_cubit.dart';
import 'package:app/features/circles/presentation/cubit/send_circle_request_state.dart';
import 'package:app/features/circles/presentation/widgets/request_sent_view.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class RequestPatientScreen extends StatefulWidget {
  const RequestPatientScreen({super.key});

  @override
  State<RequestPatientScreen> createState() => _RequestPatientScreenState();
}

class _RequestPatientScreenState extends State<RequestPatientScreen> {
  final TextEditingController _login = TextEditingController();

  @override
  void dispose() {
    _login.dispose();
    super.dispose();
  }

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
          child: BlocConsumer<SendCircleRequestCubit, SendCircleRequestState>(
            listenWhen: (
              SendCircleRequestState before,
              SendCircleRequestState after,
            ) => after.sessionEnded && !before.sessionEnded,
            listener: (BuildContext context, SendCircleRequestState state) =>
                context.go(Routes.auth),
            builder: (BuildContext context, SendCircleRequestState state) {
              final sent = state.sent;
              if (sent != null) return RequestSentView(request: sent);
              return RequestPatientForm(login: _login, state: state);
            },
          ),
        ),
      ),
    );
  }
}

class RequestPatientForm extends StatelessWidget {
  const RequestPatientForm({
    super.key,
    required this.login,
    required this.state,
  });

  final TextEditingController login;
  final SendCircleRequestState state;

  @override
  Widget build(BuildContext context) {
    final SendCircleRequestCubit cubit = context.read<SendCircleRequestCubit>();
    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: RequestPatientFields(login: login, state: state),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PillButton(
          label: context.tr('circles.send_request'),
          isLoading: state.status == SendStatus.sending,
          onPressed: () => cubit.send(),
        ),
      ],
    );
  }
}

class RequestPatientFields extends StatelessWidget {
  const RequestPatientFields({
    super.key,
    required this.login,
    required this.state,
  });

  final TextEditingController login;
  final SendCircleRequestState state;

  @override
  Widget build(BuildContext context) {
    final SendCircleRequestCubit cubit = context.read<SendCircleRequestCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StepHeader(
          title: context.tr('circles.request_title'),
          onBack: context.canPop() ? () => context.pop() : null,
        ),
        const SizedBox(height: AppSpacing.xl),
        RequestPatientLogin(controller: login, state: state, cubit: cubit),
        const SizedBox(height: AppSpacing.xl),
        RequestModeChoices(mode: state.mode, onChoose: cubit.chooseMode),
        const SizedBox(height: AppSpacing.xl),
        RequestPatientNotice(text: context.tr('circles.request_notice')),
      ],
    );
  }
}

class RequestPatientNotice extends StatelessWidget {
  const RequestPatientNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: BoxDecoration(
        color: AppSemanticColors.background,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            NoticeIcons.info,
            size: AppSizes.iconSmall,
            color: context.tokens.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class RequestPatientLogin extends StatelessWidget {
  const RequestPatientLogin({
    super.key,
    required this.controller,
    required this.state,
    required this.cubit,
  });

  final TextEditingController controller;
  final SendCircleRequestState state;
  final SendCircleRequestCubit cubit;

  static const Set<String> _fieldKeys = <String>{
    'circles.self_request',
    'circles.patient_has_circle',
    'auth.username_not_found',
  };

  @override
  Widget build(BuildContext context) {
    final String? key = state.errorKey;
    final String? loginError = _fieldKeys.contains(key)
        ? context.tr(key!)
        : null;
    return ErrorToast(
      errorKey: loginError == null ? key : null,
      child: LoginField(
        controller: controller,
        autofocus: false,
        error: state.showErrors && !state.loginValid
            ? context.tr('auth.login_invalid')
            : loginError,
        onChanged: cubit.loginChanged,
      ),
    );
  }
}

class RequestModeChoices extends StatelessWidget {
  const RequestModeChoices({
    super.key,
    required this.mode,
    required this.onChoose,
  });

  final CircleAppMode mode;
  final ValueChanged<CircleAppMode> onChoose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InsetText.header(context.tr('circles.proposed_mode')),
        const SizedBox(height: AppSpacing.sm),
        ChoiceCard(
          icon: PeopleIcons.user,
          title: context.tr('circles.mode_detailed'),
          hint: context.tr('circles.mode_detailed_hint'),
          selected: mode == CircleAppMode.detailed,
          onTap: () => onChoose(CircleAppMode.detailed),
        ),
        const SizedBox(height: AppSpacing.sm),
        ChoiceCard(
          icon: CareIcons.heart,
          title: context.tr('circles.mode_simplified'),
          hint: context.tr('circles.mode_simplified_hint'),
          selected: mode == CircleAppMode.simplified,
          onTap: () => onChoose(CircleAppMode.simplified),
        ),
      ],
    );
  }
}
