import 'package:app/features/medications/presentation/widgets/medication_form_bar.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';

import 'dart:async';

import 'package:app/core/media/photo_edit_cubit.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/overlays/app_alert.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/presentation/cubit/medication_form_data.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/medications/presentation/widgets/medication_form_body.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class MedicationForm extends StatelessWidget {
  const MedicationForm({super.key, required this.circleId, this.plan});

  final String circleId;
  final MedicationPlan? plan;

  @override
  Widget build(BuildContext context) => BlocProvider<PhotoEditCubit>(
    create: (context) => PhotoEditCubit(context.read<PhotoRepository>()),
    child: MedicationFormPage(circleId: circleId, plan: plan),
  );
}

class MedicationFormPage extends StatefulWidget {
  const MedicationFormPage({super.key, required this.circleId, this.plan});

  final String circleId;
  final MedicationPlan? plan;

  @override
  State<MedicationFormPage> createState() => _MedicationFormPageState();
}

class _MedicationFormPageState extends State<MedicationFormPage> {
  MedicationFormData? _data;
  String? _savedPlanId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= MedicationFormData(
      widget.plan,
      today: PatientClockScope.of(context).today(),
    );
  }

  @override
  void dispose() {
    _data?.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _data!.dirty || context.read<PhotoEditCubit>().state.changed;

  Future<void> _leave() async {
    if (!_dirty || await _discardAgreed()) {
      if (mounted) context.pop();
    }
  }

  Future<bool> _discardAgreed() async =>
      await showAppAlert<bool>(
        context,
        title: context.tr('medications.discard_title'),
        message: context.tr('medications.discard_message'),
        actions: [
          AppAlertAction<bool>(
            label: context.tr('common.cancel'),
            value: false,
          ),
          AppAlertAction<bool>(
            label: context.tr('medications.discard_confirm'),
            value: true,
            destructive: true,
          ),
        ],
      ) ??
      false;

  Future<void> _submit() async {
    final MedicationFormData data = _data!;
    // The plan can be saved already with only its photo left
    if (_savedPlanId == null) {
      if (!data.isReady(PatientClockScope.of(context).today())) {
        return _showIssue(data);
      }
      _savedPlanId = await _savePlan(data);
    }
    final String? planId = _savedPlanId;
    if (planId == null || !mounted) return;
    final bool photoSaved = await context.read<PhotoEditCubit>().save(
      MedicationPhoto(widget.circleId, planId),
    );
    if (!mounted) return;
    if (!photoSaved) return data.refuse('photos.save_failed');
    AppToast.show(context, 'toast.medication_saved');
    context.pop(true);
  }

  // Null when the plan was refused
  Future<String?> _savePlan(MedicationFormData data) async {
    final MedicationPlan? plan = widget.plan;
    if (plan != null && !data.dirty) return plan.id;
    final MedicationPlanDraft? draft = data.toDraft();
    if (draft == null) return null;
    final MedicationsCubit cubit = context.read<MedicationsCubit>();
    final bool saved = plan == null
        ? await cubit.create(draft)
        : await cubit.revise(plan, draft);
    if (!mounted) return null;
    if (!saved) {
      data.refuse(cubit.state.messageKey ?? 'error.unknown');
      return null;
    }
    return plan?.id ?? cubit.state.plans.lastOrNull?.id;
  }

  Future<void> _showIssue(MedicationFormData data) async {
    final MedicationFormIssue? issue = data.issue;
    if (issue == null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) await focusMedicationIssue(data, issue);
  }

  @override
  Widget build(BuildContext context) {
    final MedicationFormData data = _data!;
    final bool photoChanged = context.select(
      (PhotoEditCubit cubit) => cubit.state.changed,
    );
    final bool saving = context.select(
      (MedicationsCubit cubit) =>
          cubit.state.status == MedicationsStatus.saving,
    );
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) => PopScope(
        canPop: !data.dirty && !photoChanged,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_leave());
        },
        child: Scaffold(
          appBar: AppBar(
            centerTitle: true,
            automaticallyImplyLeading: false,
            titleSpacing: AppSpacing.lg,
            title: MedicationFormBar(
              isEdit: widget.plan != null,
              saving: saving,
              onCancel: _leave,
              onSave: _submit,
            ),
          ),
          body: MedicationFormBody(
            data: data,
            circleId: widget.circleId,
            planId: widget.plan?.id,
          ),
        ),
      ),
    );
  }
}

Future<void> focusMedicationIssue(
  MedicationFormData data,
  MedicationFormIssue issue,
) async {
  final FocusNode node = switch (issue.field) {
    MedicationFormField.name => data.nameFocus,
    MedicationFormField.strength => data.strengthFocus,
    MedicationFormField.period => data.periodFocus,
    MedicationFormField.missedAfter => data.missedAfterFocus,
    MedicationFormField.dose => data.schedules[issue.scheduleIndex!].doseFocus,
    MedicationFormField.weekdays =>
      data.schedules[issue.scheduleIndex!].weekdaysFocus,
  };
  node.requestFocus();
  final BuildContext? fieldContext = node.context;
  if (fieldContext != null) {
    await Scrollable.ensureVisible(
      fieldContext,
      duration: AppMotion.formScroll,
    );
  }
}
