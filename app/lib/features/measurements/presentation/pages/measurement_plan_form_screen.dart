import 'package:go_router/go_router.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plan_form_data.dart';
import 'package:app/core/widgets/loading/loading_note.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_loading.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_tasks_loading.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_plan_form_body.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_plan_form_bar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MeasurementPlanFormScreen extends StatefulWidget {
  const MeasurementPlanFormScreen({
    super.key,
    required this.circleId,
    this.planId,
  });

  final String circleId;
  final String? planId;

  @override
  State<MeasurementPlanFormScreen> createState() =>
      _MeasurementPlanFormScreenState();
}

class _MeasurementPlanFormScreenState extends State<MeasurementPlanFormScreen> {
  MeasurementPlanFormData? _form;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _form ??= MeasurementPlanFormData(PatientClockScope.of(context).today());
  }

  @override
  void dispose() {
    _form?.dispose();
    super.dispose();
  }

  Future<void> _save(MeasurementPlan? edited) async {
    final MeasurementPlanFormData form = _form!;
    if (!form.isReady()) return;
    setState(() => _saving = true);
    final MeasurementPlansCubit cubit = context.read<MeasurementPlansCubit>();
    final String? failure = edited == null
        ? await cubit.create(form.draft)
        : await cubit.revise(edited, form.draft);
    if (!mounted) return;
    if (failure == null) {
      AppToast.show(context, 'toast.measurement_plan_saved');
      context.pop(true);
      return;
    }
    setState(() => _saving = false);
    if (!form.refuse(failure)) {
      AppToast.show(context, failure, kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MeasurementPlansState state = context
        .watch<MeasurementPlansCubit>()
        .state;
    final bool isNew = widget.planId == null;
    final MeasurementPlan? edited = state.active(
      (MeasurementPlan plan) => plan.id == widget.planId,
    );
    if (!isNew && edited == null) {
      return MeasurementPlanFormUnavailable(
        state: state,
        circleId: widget.circleId,
      );
    }
    final MeasurementPlanFormData form = _form!;
    if (edited != null) form.fill(edited);
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) {
        final MeasurementPlan? existing = isNew
            ? state.active((MeasurementPlan plan) => plan.kind == form.kind)
            : null;
        return Scaffold(
          appBar: measurementPlanFormBar(
            context,
            isNew: isNew,
            onSave: _saving || existing != null ? null : () => _save(edited),
          ),
          body: MeasurementPlanFormBody(
            form: form,
            circleId: widget.circleId,
            isNew: isNew,
            existing: existing,
          ),
        );
      },
    );
  }
}

class MeasurementPlanFormUnavailable extends StatelessWidget {
  const MeasurementPlanFormUnavailable({
    super.key,
    required this.state,
    required this.circleId,
  });

  final MeasurementPlansState state;
  final String circleId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: switch (state.status) {
        MeasurementLoadStatus.initial ||
        MeasurementLoadStatus.loading => const LoadingNote(),
        MeasurementLoadStatus.failure => TextButton(
          onPressed: () => context.read<MeasurementPlansCubit>().load(circleId),
          child: Text(context.tr(state.errorKey ?? 'error.unknown')),
        ),
        MeasurementLoadStatus.ready => Text(
          context.tr('error.resource_not_found'),
        ),
      },
    ),
  );
}
