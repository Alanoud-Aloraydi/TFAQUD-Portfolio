import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/components/task_button_role.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

class TaskButton extends StatelessWidget {
  const TaskButton({
    super.key,
    required this.role,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
  });

  final TaskButtonRole role;
  final IconData icon;
  final String label;

  final VoidCallback? onPressed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final String? said = semanticLabel;
    final Widget words = Text(label, textAlign: TextAlign.center);
    final Widget button = OutlinedButton.icon(
      style: role.style,
      onPressed: onPressed,
      icon: Icon(
        icon,
        size: role == TaskButtonRole.answer
            ? AppSizes.icon
            : AppSizes.iconSmall,
      ),
      label: said == null ? words : ExcludeSemantics(child: words),
    );
    if (said == null) return button;
    return MergeSemantics(
      child: Semantics(label: spoken(said), child: button),
    );
  }
}

class TaskButtonGrid extends StatelessWidget {
  const TaskButtonGrid({
    super.key,
    this.answer,
    this.choices = const <Widget>[],
  });

  final Widget? answer;

  final List<Widget> choices;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      ?answer,
      for (int first = 0; first < choices.length; first += 2) ...<Widget>[
        if (first > 0 || answer != null) const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: choices[first]),
              if (first + 1 < choices.length) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: choices[first + 1]),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}
