import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

enum TodayRowTone { normal, attention, danger }

class TodayRowCard extends StatelessWidget {
  const TodayRowCard({
    super.key,
    required this.child,
    this.tone = TodayRowTone.normal,
  });

  final Widget child;
  final TodayRowTone tone;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: switch (tone) {
          TodayRowTone.normal => AppSemanticColors.surfaceContent,
          TodayRowTone.attention => AppSemanticColors.surfaceContent,
          TodayRowTone.danger => Theme.of(context).colorScheme.errorContainer,
        },
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: switch (tone) {
          TodayRowTone.normal => null,
          TodayRowTone.attention => Border.all(
            color: AppSemanticColors.borderAttention,
          ),
          TodayRowTone.danger => Border.all(color: context.tokens.error),
        },
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: child,
      ),
    );
  }
}

class TodayTaskKindIcon extends StatelessWidget {
  const TodayTaskKindIcon({
    super.key,
    required this.icon,
    required this.background,
  });

  final IconData icon;
  final Color background;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: AppSizes.avatar,
      height: AppSizes.avatar,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(
        icon,
        size: AppSizes.iconSmall,
        color: AppSettingsTileColors.onTile,
      ),
    ),
  );
}
