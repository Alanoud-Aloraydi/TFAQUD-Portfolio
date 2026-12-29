import 'package:app/core/constants/icons/tafaqod_phosphor_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/feedback/status_pill.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

class GroupHeader extends StatelessWidget {
  const GroupHeader({
    super.key,
    required this.title,
    required this.expanded,
    required this.onToggle,
    this.count,
    this.icon,
    this.ink,
    this.countFill,
  });

  final String title;
  final bool expanded;

  final VoidCallback? onToggle;
  final int? count;
  final IconData? icon;

  final Color? ink;
  final Color? countFill;

  static const double _glyphMargin = 1.5;

  @override
  Widget build(BuildContext context) {
    final bool collapsible = onToggle != null;
    return MergeSemantics(
      child: Semantics(
        button: collapsible,
        expanded: collapsible ? expanded : null,
        onTap: onToggle,
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(AppRadius.m),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touch),
            child: Row(
              children: <Widget>[
                if (icon case final IconData shown) ...<Widget>[
                  Transform.translate(
                    offset: Offset(
                      Directionality.of(context) == TextDirection.rtl
                          ? _glyphMargin
                          : -_glyphMargin,
                      0,
                    ),
                    child: Icon(shown, color: ink, size: 17),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: GroupTitle(
                    title: title,
                    count: count,
                    ink: ink,
                    countFill: countFill,
                  ),
                ),
                if (collapsible) FoldAffordance(expanded: expanded, ink: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GroupTitle extends StatelessWidget {
  const GroupTitle({
    super.key,
    required this.title,
    this.count,
    this.ink,
    this.countFill,
  });

  final String title;
  final int? count;
  final Color? ink;
  final Color? countFill;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Flexible(
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: ink),
        ),
      ),
      if (count != null) ...<Widget>[
        const SizedBox(width: AppSpacing.sm),
        StatusPill(
          text: '$count',
          background: countFill ?? AppSemanticColors.selectedSurface,
          foreground: AppSemanticColors.textPrimary,
        ),
      ],
    ],
  );
}

class FoldAffordance extends StatelessWidget {
  const FoldAffordance({super.key, required this.expanded, this.ink});

  final bool expanded;
  final Color? ink;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(
        context.tr(expanded ? 'common.hide' : 'common.show'),
        style: Theme.of(context).textTheme.labelSmall,
      ),
      const SizedBox(width: AppSpacing.xs),
      Icon(
        expanded
            ? TafaqodPhosphorIcons.caretUp
            : TafaqodPhosphorIcons.caretDown,
        size: 16,
        color: ink,
      ),
    ],
  );
}
