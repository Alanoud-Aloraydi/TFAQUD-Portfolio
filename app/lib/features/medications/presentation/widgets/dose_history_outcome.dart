import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/widgets/layout/recorder_line.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/core/widgets/status/status_badge.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/presentation/widgets/dose_row_status.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class DoseHistoryOutcome extends StatelessWidget {
  const DoseHistoryOutcome({
    super.key,
    required this.occurrence,
    required this.status,
    this.circleId,
  });

  final DoseOccurrence occurrence;

  final DoseRowStatus? status;

  final String? circleId;

  @override
  Widget build(BuildContext context) {
    if ((occurrence.record, status) case (
      final DoseRecord record,
      final DoseRowStatus pill,
    )) {
      final String? name = record.recordedByName;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          StatusBadge(text: pill.label, tone: pill.tone),
          if ((circleId, name) case (final String circle, final String who))
            RecorderLine(
              name: who,
              photo: PhotoRef.person(circle, record.recordedByAccountId),
              avatarCode: record.recordedByAvatarCode,
              large: true,
            ),
        ],
      );
    }
    return DoseTimingBadge(
      state: occurrence.timingState,
      scheduledOn: occurrence.scheduledOn,
    );
  }
}

class DoseTimingBadge extends StatelessWidget {
  const DoseTimingBadge({
    super.key,
    required this.state,
    required this.scheduledOn,
  });

  final DoseTimingState? state;
  final DateTime scheduledOn;

  @override
  Widget build(BuildContext context) {
    final DoseTimingState? state = this.state;
    if (state == null) return const SizedBox.shrink();
    final DateTime yesterday = DateUtils.dateOnly(
      PatientClockScope.of(context).today(),
    ).subtract(const Duration(days: 1));
    final bool recentMissed =
        state == DoseTimingState.missed &&
        !DateUtils.dateOnly(scheduledOn).isBefore(yesterday);
    return StatusBadge(
      text: context.tr(
        recentMissed
            ? 'medications.timing.unrecorded'
            : 'medications.timing.${state.name}',
      ),
      tone: switch (state) {
        DoseTimingState.upcoming => StatusTone.info,
        DoseTimingState.due || DoseTimingState.late => StatusTone.attention,
        DoseTimingState.missed =>
          recentMissed ? StatusTone.attention : StatusTone.danger,
      },
    );
  }
}

enum DoseControlsLayout { regular, today, attention }
