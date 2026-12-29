import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/presentation/cubit/reading_form_data.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_ranges_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_readings_cubit.dart';
import 'package:app/features/measurements/presentation/widgets/reading_form_sections.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<bool> showMeasurementReadingSheet(
  BuildContext context, {
  MeasurementOccurrence? occurrence,
}) async =>
    await showGlassSheet<bool>(
      context,
      title: context.tr('measurements.record_reading'),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<MeasurementReadingsCubit>()),
          BlocProvider(
            create: (_) =>
                MeasurementRangesCubit(context.read<MeasurementsUseCase>())
                  ..load(context.read<MeasurementReadingsCubit>().circleId!),
          ),
        ],
        child: MeasurementReadingSheet(occurrence: occurrence),
      ),
    ) ??
    false;

class MeasurementReadingSheet extends StatefulWidget {
  const MeasurementReadingSheet({super.key, this.occurrence});

  final MeasurementOccurrence? occurrence;

  @override
  State<MeasurementReadingSheet> createState() =>
      _MeasurementReadingSheetState();
}

class _MeasurementReadingSheetState extends State<MeasurementReadingSheet> {
  late final ReadingFormData _form = ReadingFormData(
    kind: widget.occurrence?.kind ?? MeasurementKind.bp,
    measurementState: widget.occurrence?.measurementState,
  );
  bool _saving = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final PatientClock clock = PatientClockScope.of(context);
    final MeasurementReadingDraft? draft = _form.draft(clock);
    if (draft == null) return;
    setState(() => _saving = true);
    final String? failure = await context
        .read<MeasurementReadingsCubit>()
        .record(draft, clock: clock, occurrence: widget.occurrence);
    if (!mounted) return;
    if (failure != null) {
      setState(() => _saving = false);
      _form.refuse(failure);
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String saved = context.tr('toast.reading_saved');
    Navigator.of(context).pop(true);
    AppToast.showText(messenger, saved);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => ReadingFormSections(
      form: _form,
      kindFixed: widget.occurrence != null,
      onSave: _saving ? null : _save,
    ),
  );
}
