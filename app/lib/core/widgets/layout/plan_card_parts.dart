library;

import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

export 'package:app/core/widgets/buttons/edit_action.dart';

class PlanDetailsToggle extends StatelessWidget {
  const PlanDetailsToggle({
    super.key,
    required this.label,
    required this.expanded,
    required this.onTap,
    this.start,
  });

  final String label;
  final bool expanded;
  final VoidCallback onTap;
  final String? start;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? start = this.start;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touch),
          child: Row(
            children: [
              if (start != null) ...[
                const ExcludeSemantics(
                  child: Icon(
                    CupertinoIcons.calendar,
                    size: AppSizes.iconSmall,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    start,
                    style: text.bodySmall,
                    semanticsLabel: spoken(start),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.end,
                  style: text.labelMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              ExcludeSemantics(
                child: Icon(
                  expanded
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                  size: AppSizes.iconSmall,
                  color: AppSemanticColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
