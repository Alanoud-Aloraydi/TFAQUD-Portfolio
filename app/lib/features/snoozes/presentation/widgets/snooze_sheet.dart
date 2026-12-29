import 'package:app/core/localization/arabic_names.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:app/core/widgets/pickers/ruler_picker.dart';
import 'package:app/features/snoozes/domain/entities/snooze_limit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

Future<int?> showSnoozeSheet(
  BuildContext context, {
  required Duration limit,
  required PatientClock clock,
}) => showGlassSheet<int>(
  context,
  title: context.tr('reminders.snooze_title'),
  builder: (_) => SnoozeBody(maxMinutes: limit.inMinutes, clock: clock),
);

class SnoozeBody extends StatefulWidget {
  const SnoozeBody({super.key, required this.maxMinutes, required this.clock});

  final int maxMinutes;
  final PatientClock clock;

  @override
  State<SnoozeBody> createState() => _SnoozeBodyState();
}

class _SnoozeBodyState extends State<SnoozeBody> {
  late int _minutes = widget.maxMinutes < 15 ? widget.maxMinutes : 15;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SnoozeHeader(minutes: _minutes, clock: widget.clock),
        const SizedBox(height: AppSpacing.md),
        if (widget.maxMinutes > snoozeStepMinutes)
          SnoozeRuler(
            maxMinutes: widget.maxMinutes,
            minutes: _minutes,
            onChanged: (int value) => setState(() => _minutes = value),
          ),
        const SizedBox(height: AppSpacing.sm),
        SnoozeLimitNote(maxMinutes: widget.maxMinutes),
        const SizedBox(height: AppSpacing.lg),
        PillButton(
          label: context.tr('reminders.snooze_confirm'),
          onPressed: () => Navigator.pop<int>(context, _minutes),
        ),
      ],
    );
  }
}

class SnoozeLimitNote extends StatelessWidget {
  const SnoozeLimitNote({super.key, required this.maxMinutes});

  final int maxMinutes;

  @override
  Widget build(BuildContext context) {
    final bool limited = maxMinutes < maxSnooze.inMinutes;
    return Text(
      context.tr(
        limited ? 'reminders.snooze_limit_next' : 'reminders.snooze_limit',
        args: <String>[durationText(context, maxMinutes)],
      ),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.tokens.textSecondary),
    );
  }
}

class SnoozeRuler extends StatelessWidget {
  const SnoozeRuler({
    super.key,
    required this.maxMinutes,
    required this.minutes,
    required this.onChanged,
  });

  final int maxMinutes;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return RulerPicker(
      min: snoozeStepMinutes,
      max: maxMinutes,
      step: snoozeStepMinutes,
      value: minutes,
      onChanged: onChanged,
      semanticLabel: context.tr('reminders.snooze_title'),
      valueLabel: (int value) => afterDuration(context, value),
      isMajor: (int value) => value % 30 == 0,
      tickLabel: (int value) => value % 60 == 0
          ? context.tr(
              'reminders.snooze_hours_tick',
              args: <String>['${value ~/ 60}'],
            )
          : '',
    );
  }
}

class SnoozeHeader extends StatelessWidget {
  const SnoozeHeader({super.key, required this.minutes, required this.clock});

  final int minutes;
  final PatientClock clock;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String at = wallTimeText(clock.now().add(Duration(minutes: minutes)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          afterDuration(context, minutes),
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        Text(
          context.tr('reminders.snooze_at', args: <String>[at]),
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: context.tokens.textSecondary),
        ),
      ],
    );
  }
}
