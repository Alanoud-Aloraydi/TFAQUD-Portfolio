import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/duration_text.dart';
import 'package:app/core/widgets/pickers/ruler_picker.dart';
import 'package:app/features/snoozes/domain/entities/snooze_limit.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class SimplifiedSnoozeBody extends StatelessWidget {
  const SimplifiedSnoozeBody({
    super.key,
    required this.minutes,
    required this.maxMinutes,
    required this.clock,
    required this.onChanged,
  });

  final int minutes;
  final int maxMinutes;

  final String clock;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      SimplifiedSnoozeHeader(
        minutes: maxMinutes > 0 ? minutes : null,
        clock: clock,
      ),
      if (maxMinutes > snoozeStepMinutes) ...<Widget>[
        SimplifiedSnoozeRuler(
          maxMinutes: maxMinutes,
          minutes: minutes,
          onChanged: onChanged,
        ),
        const SizedBox(height: 12),
        SimplifiedSnoozeSteps(
          maxMinutes: maxMinutes,
          minutes: minutes,
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
      ],
      SimplifiedSnoozeNote(maxMinutes: maxMinutes),
    ],
  );
}

class SimplifiedSnoozeNote extends StatelessWidget {
  const SimplifiedSnoozeNote({super.key, required this.maxMinutes});

  final int maxMinutes;

  @override
  Widget build(BuildContext context) => Text(
    maxMinutes <= 0
        ? context.tr('reminders.snooze_none')
        : context.tr(
            maxMinutes < maxSnooze.inMinutes
                ? 'reminders.snooze_limit_next'
                : 'reminders.snooze_limit',
            args: <String>[durationText(context, maxMinutes)],
          ),
    textAlign: TextAlign.center,
    style: SimplifiedStyle.text(
      SimplifiedStyle.body,
      color: SimplifiedColors.onDarkMuted,
    ),
  );
}

class SimplifiedSnoozeSteps extends StatelessWidget {
  const SimplifiedSnoozeSteps({
    super.key,
    required this.maxMinutes,
    required this.minutes,
    required this.onChanged,
  });

  final int maxMinutes;
  final int minutes;
  final ValueChanged<int> onChanged;

  static const int _step = snoozeStepMinutes;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      SimplifiedSnoozeStep(
        key: const Key('snooze-less'),
        icon: ActionIcons.minus,
        onPressed: minutes > _step ? () => onChanged(minutes - _step) : null,
      ),
      SimplifiedSnoozeStep(
        key: const Key('snooze-more'),
        icon: ActionIcons.plus,
        onPressed: minutes < maxMinutes
            ? () => onChanged(minutes + _step)
            : null,
      ),
    ],
  );
}

class SimplifiedSnoozeStep extends StatelessWidget {
  const SimplifiedSnoozeStep({
    super.key,
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 64,
      height: 64,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: SimplifiedColors.surface.withValues(alpha: .16),
          foregroundColor: SimplifiedColors.surface,
          disabledBackgroundColor: SimplifiedColors.surface.withValues(
            alpha: .06,
          ),
          disabledForegroundColor: SimplifiedColors.onDarkMuted,
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
        child: Icon(icon, size: 30),
      ),
    ),
  );
}

class SimplifiedSnoozeHeader extends StatelessWidget {
  const SimplifiedSnoozeHeader({
    super.key,
    required this.minutes,
    required this.clock,
  });

  final int? minutes;

  final String clock;

  @override
  Widget build(BuildContext context) {
    const Color ink = SimplifiedColors.surface;
    return Column(
      children: <Widget>[
        Text(
          context.tr('simplified_mode.when_remind'),
          textAlign: TextAlign.center,
          style: SimplifiedStyle.head(28, color: ink),
        ),
        const SizedBox(height: 28),
        if (minutes case final int chosen) ...<Widget>[
          Text(
            afterDuration(context, chosen),
            textAlign: TextAlign.center,
            style: SimplifiedStyle.head(SimplifiedStyle.hero, color: ink),
          ),
          Text(
            clock,
            textAlign: TextAlign.center,
            style: SimplifiedStyle.text(
              SimplifiedStyle.title,
              color: SimplifiedColors.onDarkMuted,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }
}

class SimplifiedSnoozeRuler extends StatelessWidget {
  const SimplifiedSnoozeRuler({
    super.key,
    required this.maxMinutes,
    required this.minutes,
    required this.onChanged,
  });

  final int maxMinutes;
  final int minutes;
  final ValueChanged<int> onChanged;

  static const RulerLook _look = RulerLook(
    scale: 1.6,
    mark: SimplifiedColors.accent,
    major: SimplifiedColors.surface,
    minor: SimplifiedColors.onDarkMuted,
    label: SimplifiedColors.onDarkMuted,
  );

  @override
  Widget build(BuildContext context) => RulerPicker(
    min: snoozeStepMinutes,
    max: maxMinutes,
    step: snoozeStepMinutes,
    value: minutes,
    onChanged: onChanged,
    semanticLabel: context.tr('simplified_mode.when_remind'),
    valueLabel: (int value) => afterDuration(context, value),
    isMajor: (int value) => value % 30 == 0,
    tickLabel: (int value) => value % 60 == 0
        ? context.tr(
            'reminders.snooze_hours_tick',
            args: <String>['${value ~/ 60}'],
          )
        : '',
    look: _look,
  );
}
