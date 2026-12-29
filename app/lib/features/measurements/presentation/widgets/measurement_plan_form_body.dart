import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plan_form_data.dart';
import 'package:app/core/navigation/care_item_routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/layout/info_row.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_row.dart';
import 'package:app/core/widgets/navigation/glass_segmented_control.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_ranges_cubit.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_answer.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_plan_form_schedule.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_readings_history.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class MeasurementPlanFormBody extends StatelessWidget {
  const MeasurementPlanFormBody({
    super.key,
    required this.form,
    required this.circleId,
    required this.isNew,
    required this.existing,
  });

  final MeasurementPlanFormData form;
  final String circleId;
  final bool isNew;
  final MeasurementPlan? existing;

  @override
  Widget build(BuildContext context) {
    final MeasurementPlan? existing = this.existing;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        MeasurementPlanKindSection(
          kind: form.kind,
          isNew: isNew,
          onChanged: (value) => form.answer(() => form.kind = value),
        ),
        if (existing != null) ...[
          const SizedBox(height: AppSpacing.md),
          MeasurementPlanExistingNotice(
            circleId: circleId,
            planId: existing.id,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        MeasurementPlanFormSchedule(form: form, isNew: isNew),
        const SizedBox(height: AppSpacing.xl),
        MeasurementRangesBox(
          circleId: circleId,
          kind: form.kind,
          states: <String?>[
            for (final item in form.schedule.readings) item.measurementState,
          ],
        ),
        if (!isNew)
          MeasurementPlanFormNote(
            text: context.tr(
              'measurements.edit_effective_hint',
              args: [calendarDate(context, form.schedule.start)],
            ),
          ),
      ],
    );
  }
}

class MeasurementPlanFormNote extends StatelessWidget {
  const MeasurementPlanFormNote({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Text(text, style: style),
  );
}

class MeasurementRangesBox extends StatelessWidget {
  const MeasurementRangesBox({
    super.key,
    required this.circleId,
    required this.kind,
    this.states = const <String?>[],
  });

  final String circleId;
  final MeasurementKind kind;

  final List<String?> states;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MeasurementRangesCubit, MeasurementRangesState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          final NormalRanges? ranges = state.ranges;
          if (ranges == null) {
            return TextButton(
              onPressed: () =>
                  context.read<MeasurementRangesCubit>().load(circleId),
              child: Text(context.tr(state.errorKey ?? 'error.unknown')),
            );
          }
          return MeasurementRangeCards(
            circleId: circleId,
            ranges: <NormalRange>[
              if (kind == MeasurementKind.bp)
                ?ranges.of(MeasurementKind.bp)
              else
                for (final String group in _groups())
                  ?ranges.of(MeasurementKind.glucose, group),
            ],
          );
        },
      );

  List<String> _groups() {
    final Set<String> used = {
      for (final String? state in states) normalRangeState(state),
    };
    return <String>[
      for (final String group in const <String>['fasting', 'after_meal'])
        if (used.isEmpty || used.contains(group)) group,
    ];
  }
}

class MeasurementPlanKindSection extends StatelessWidget {
  const MeasurementPlanKindSection({
    super.key,
    required this.kind,
    required this.isNew,
    required this.onChanged,
  });

  final MeasurementKind kind;
  final bool isNew;
  final ValueChanged<MeasurementKind> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!isNew) {
      return InsetGroup(
        children: <Widget>[
          InfoRow(
            label: context.tr('measurements.measurement'),
            value: measurementKindTitle(context, kind),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.inset),
          child: Text(
            context.tr('measurements.measurement'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassSegmentedControl<MeasurementKind>(
          segments: <MeasurementKind, String>{
            MeasurementKind.glucose: context.tr('measurements.glucose'),
            MeasurementKind.bp: context.tr('measurements.bp'),
          },
          selected: kind,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class MeasurementPlanExistingNotice extends StatelessWidget {
  const MeasurementPlanExistingNotice({
    super.key,
    required this.circleId,
    required this.planId,
  });

  final String circleId;
  final String planId;

  @override
  Widget build(BuildContext context) => InsetGroup(
    footer: context.tr('measurements.active_plan_exists'),
    children: [
      InsetRow(
        label: context.tr('measurements.edit_plan'),
        leading: const Icon(ActionIcons.pencil),
        showChevron: true,
        onTap: () {
          final router = GoRouter.of(context);
          final path = CareItemRoutes.editMeasurement(circleId, planId);
          context.pop();
          router.push(path);
        },
      ),
    ],
  );
}
