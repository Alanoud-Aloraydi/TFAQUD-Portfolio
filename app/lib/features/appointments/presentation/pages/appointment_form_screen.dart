import 'package:app/features/appointments/presentation/cubit/appointment_form_data.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/loading/loading_note.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/presentation/cubit/appointment_companions_cubit.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_cubit.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_loading.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_form_bar.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_form_body.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AppointmentFormScreen extends StatefulWidget {
  const AppointmentFormScreen({
    super.key,
    required this.circleId,
    this.appointmentId,
  });

  final String circleId;
  final String? appointmentId;

  @override
  State<AppointmentFormScreen> createState() => _AppointmentFormScreenState();
}

class _AppointmentFormScreenState extends State<AppointmentFormScreen> {
  AppointmentFormData? _form;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _form ??= AppointmentFormData(PatientClockScope.of(context).today());
  }

  @override
  void dispose() {
    _form?.dispose();
    super.dispose();
  }

  CareAppointment? _edited(List<CareAppointment> visits) {
    for (final CareAppointment visit in visits) {
      if (visit.id == widget.appointmentId) return visit;
    }
    return null;
  }

  Future<void> _save(CareAppointment? edited) async {
    final AppointmentFormData form = _form!;
    if (_saving || !form.isReady(PatientClockScope.of(context).now())) return;
    setState(() => _saving = true);
    final AppointmentsCubit cubit = context.read<AppointmentsCubit>();
    final String? refused = edited == null
        ? await cubit.create(widget.circleId, form.draft)
        : await cubit.revise(widget.circleId, edited, form.draft);
    if (!mounted) return;
    if (refused == null) {
      AppToast.show(context, 'toast.appointment_saved');
      context.pop(true);
      return;
    }
    setState(() => _saving = false);
    // The server checks the visit time again
    if (refused == 'appointments.time_in_past') {
      form.refuse(refused);
    } else {
      AppToast.show(context, refused, kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppointmentsState state = context.watch<AppointmentsCubit>().state;
    final bool editing = widget.appointmentId != null;
    final CareAppointment? edited = _edited(state.appointments);
    if (editing && edited == null) {
      return AppointmentFormMissing(state: state, circleId: widget.circleId);
    }
    if (edited != null) _form!.fill(edited);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        titleSpacing: AppSpacing.lg,
        title: AppointmentFormBar(
          editing: editing,
          onSave: _saving ? null : () => _save(edited),
        ),
      ),
      body: AppointmentFormBody(
        form: _form!,
        circleId: widget.circleId,
        editing: editing,
        companions: context.watch<AppointmentCompanionsCubit>().state,
      ),
    );
  }
}

class AppointmentFormMissing extends StatelessWidget {
  const AppointmentFormMissing({
    super.key,
    required this.state,
    required this.circleId,
  });

  final AppointmentsState state;
  final String circleId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: switch (state.status) {
          AppointmentsLoadStatus.initial ||
          AppointmentsLoadStatus.loading => const LoadingNote(),
          AppointmentsLoadStatus.failure => TextButton(
            onPressed: () => context.read<AppointmentsCubit>().load(circleId),
            child: Text(context.tr(state.errorKey ?? 'error.unknown')),
          ),
          AppointmentsLoadStatus.ready => Text(
            context.tr('error.resource_not_found'),
          ),
        },
      ),
    );
  }
}
