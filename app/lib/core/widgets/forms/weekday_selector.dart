import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/weekdays.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class WeekdaySelector extends StatelessWidget {
  const WeekdaySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool every = isEveryDay(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FilterChip(
          label: Text(context.tr('weekday_picker.all_days')),
          selected: every,
          onSelected: (_) => onChanged(<int>{...allWeekdays}),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final List<int> row in <List<int>>[
          weekOrder.sublist(0, 4),
          weekOrder.sublist(4),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: <Widget>[
                for (final int day in row) ...<Widget>[
                  if (day != row.first) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: WeekdayBox(
                      label: context.tr('medications.weekday_pick.$day'),
                      semanticLabel: context.tr('medications.weekday.$day'),
                      selected: selected.contains(day),
                      onTap: () => onChanged(toggleWeekday(selected, day)),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class WeekdayBox extends StatelessWidget {
  const WeekdayBox({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final String? semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    onTap: onTap,
    label: spoken(semanticLabel ?? label),
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: SizedBox(
        height: AppSizes.touch,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: selected
                ? AppSemanticColors.selectedSurface
                : AppSemanticColors.surfaceContent,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected
                    ? AppSemanticColors.selectedSurface
                    : context.tokens.borderControl,
              ),
            ),
          ),
          child: Center(
            child: Text(label, style: Theme.of(context).chipTheme.labelStyle),
          ),
        ),
      ),
    ),
  );
}
