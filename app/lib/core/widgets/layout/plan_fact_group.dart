import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/layout/plan_fact_row.dart';
import 'package:flutter/material.dart';

class PlanFactGroup extends StatelessWidget {
  const PlanFactGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: context.tokens.textSecondary,
              fontWeight: AppTextTheme.semibold,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: AppSemanticColors.background,
            shape: AppRadius.shape(AppRadius.s),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < children.length; i++) ...<Widget>[
                  if (i > 0)
                    const Divider(
                      height: AppSizes.divider,
                      indent: planFactLeadingSize + AppSpacing.md,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class PlanInfoBox extends StatelessWidget {
  const PlanInfoBox({super.key, required this.child, this.emphasis = false});

  final Widget child;

  final bool emphasis;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppSemanticColors.surfaceContent,
      border: Border.all(
        color: emphasis
            ? AppSemanticColors.textSupporting
            : AppSemanticColors.borderSubtle,
        width: emphasis ? 2 : 1,
      ),
      borderRadius: BorderRadius.circular(AppRadius.field),
    ),
    child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: child),
  );
}
