import 'package:app/features/medications/domain/entities/dose_snooze.dart';
import 'package:app/features/snoozes/presentation/widgets/snooze_task_button.dart';
import 'package:app/core/localization/care_voice.dart';
import 'package:app/core/theme/components/task_button_role.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/buttons/task_button.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/overlays/skip_reason_sheet.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/core/widgets/pickers/time_picker_sheet.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/presentation/cubit/medication_occurrences_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DoseTaskButtons extends StatelessWidget {
  const DoseTaskButtons({
    super.key,
    required this.occurrence,
    required this.isToday,
    this.circleId,
  });

  final DoseOccurrence occurrence;
  final bool isToday;
  final String? circleId;

  @override
  Widget build(BuildContext context) {
    String say(String key) => CareVoice.tr(context, circleId, key);
    return TaskButtonGrid(
      answer: TaskButton(
        role: TaskButtonRole.answer,
        icon: CupertinoIcons.checkmark,
        label: say('medications.taken_short'),
        semanticLabel: '${say('medications.taken_short')}، ${occurrence.name}',
        onPressed: () =>
            takeDoseAtDifferentTime(context, occurrence, circleId: circleId),
      ),
      choices: <Widget>[
        if (isToday && circleId != null)
          SnoozeTaskButton(
            task: occurrence.snoozable(circleId!),
            shared: occurrence.snooze,
            limit: () => doseSnoozeLimit(
              occurrence,
              context.read<MedicationOccurrencesCubit>().state.occurrences,
              PatientClockScope.of(context),
              DateTime.now().toUtc(),
            ),
          ),
        TaskButton(
          role: TaskButtonRole.skip,
          icon: CupertinoIcons.minus_circle,
          label: context.tr('medications.skip_short'),
          onPressed: () => skipDose(context, occurrence, circleId: circleId),
        ),
      ],
    );
  }
}

Widget doseRegularControls(
  BuildContext context, {
  required DoseOccurrence occurrence,
  required bool isToday,
  String? circleId,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (isToday) ...[
        FilledButton.icon(
          onPressed: () => takeDoseNow(context, occurrence, circleId: circleId),
          icon: const Icon(CupertinoIcons.checkmark),
          label: Text(
            CareVoice.tr(context, circleId, 'medications.taken_now_action'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      OutlinedButton(
        onPressed: () =>
            takeDoseAtDifferentTime(context, occurrence, circleId: circleId),
        child: Text(context.tr('medications.different_time_action')),
      ),
      TextButton(
        onPressed: () => skipDose(context, occurrence, circleId: circleId),
        child: Text(context.tr('medications.skip_action')),
      ),
    ],
  );
}

Future<void> takeDoseNow(
  BuildContext context,
  DoseOccurrence occurrence, {
  String? circleId,
}) async {
  final String? messageKey = await context
      .read<MedicationOccurrencesCubit>()
      .take(occurrence);
  if (context.mounted) {
    showDoseAnswer(context, messageKey, circleId, taken: true);
  }
}

Future<void> takeDoseAtDifferentTime(
  BuildContext context,
  DoseOccurrence occurrence, {
  String? circleId,
}) async {
  final takenAt = await selectTakenTime(
    context,
    occurrence.scheduledOn,
    circleId: circleId,
  );
  if (takenAt == null || !context.mounted) return;
  final String? messageKey = await context
      .read<MedicationOccurrencesCubit>()
      .take(occurrence, takenAt);
  if (context.mounted) {
    showDoseAnswer(context, messageKey, circleId, taken: true);
  }
}

Future<void> skipDose(
  BuildContext context,
  DoseOccurrence occurrence, {
  String? circleId,
}) async {
  final draft = await selectSkippedDose(context);
  if (draft == null || !context.mounted) return;
  final String? messageKey = await context
      .read<MedicationOccurrencesCubit>()
      .record(occurrence, draft);
  if (context.mounted) {
    showDoseAnswer(context, messageKey, circleId, taken: false);
  }
}

Future<DateTime?> selectTakenTime(
  BuildContext context,
  DateTime scheduledOn, {
  String? circleId,
}) async {
  final PatientClock clock = PatientClockScope.of(context);
  final selected = await showTafaqodTimeSheet(
    context,
    initialTime: TimeOfDay.fromDateTime(clock.now()),
    title: CareVoice.tr(context, circleId, 'medications.actual_time'),
  );
  if (selected == null) return null;
  return clock.momentOf(scheduledOn, '${selected.hour}:${selected.minute}');
}

void showDoseRefusal(BuildContext context, String? messageKey) {
  if (messageKey == null) return;
  AppToast.show(context, messageKey, kind: ToastKind.error);
}

void showDoseAnswer(
  BuildContext context,
  String? messageKey,
  String? circleId, {
  required bool taken,
}) {
  if (messageKey != null) return showDoseRefusal(context, messageKey);
  AppToast.showText(
    ScaffoldMessenger.of(context),
    CareVoice.tr(
      context,
      circleId,
      taken ? 'medications.taken_status' : 'medications.skipped_status',
    ),
  );
}

Future<DoseRecordDraft?> selectSkippedDose(BuildContext context) async {
  final SkipReasonChoice<DoseSkipReason>? choice = await showSkipReasonSheet(
    context,
    title: context.tr('medications.skip_title'),
    message: context.tr('medications.skip_reason_optional'),
    reasons: <DoseSkipReason, String>{
      for (final DoseSkipReason reason in DoseSkipReason.values)
        reason: context.tr('medications.skip_reason.${reason.name}'),
    },
    other: DoseSkipReason.other,
    noteLabel: context.tr('medications.skip_reason_note'),
    confirmLabel: context.tr('medications.skip_confirm'),
  );
  if (choice == null) return null;
  return DoseRecordDraft(
    outcome: DoseOutcome.skipped,
    skipReason: choice.reason,
    skipReasonNote: choice.note,
  );
}
