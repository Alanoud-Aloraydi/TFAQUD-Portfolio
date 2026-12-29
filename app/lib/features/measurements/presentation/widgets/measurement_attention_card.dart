import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/layout/record_item_card.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:flutter/cupertino.dart';

class MeasurementAttentionCard extends StatelessWidget {
  const MeasurementAttentionCard({
    super.key,
    required this.kind,
    required this.title,
    required this.status,
    required this.actions,
    this.lines = const <Widget>[],
  });

  final MeasurementKind kind;
  final Widget title;
  final Widget status;
  final List<Widget> lines;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: RecordItemCard(
      leading: Icon(
        kind == MeasurementKind.glucose
            ? CupertinoIcons.drop
            : CupertinoIcons.heart,
      ),
      title: title,
      status: status,
      body: <Widget>[
        ...lines,
        Wrap(spacing: AppSpacing.sm, children: actions),
      ],
    ),
  );
}

abstract final class MeasurementAttention {
  static List<MeasurementOccurrence> missed(
    List<MeasurementOccurrence> tasks,
  ) => tasks.where((item) => item.status == MeasurementStatus.missed).toList();

  static List<MeasurementReading> outside(
    List<MeasurementReading> readings,
    PatientClock clock,
  ) => readings
      .where(
        (item) =>
            item.outsideTarget == true &&
            item.followedUpAt == null &&
            item.measuredAt != null &&
            clock.today(item.measuredAt!) == clock.today(),
      )
      .toList();

  static int count(
    List<MeasurementOccurrence> tasks,
    List<MeasurementReading> readings,
    PatientClock clock,
  ) => missed(tasks).length + outside(readings, clock).length;
}
