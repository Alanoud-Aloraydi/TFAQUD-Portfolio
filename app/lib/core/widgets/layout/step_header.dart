import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/back_link.dart';
import 'package:app/core/widgets/navigation/glass_icon_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.onClose,
    this.step,
    this.totalSteps,
    this.trailing,
  }) : assert(onBack == null || onClose == null),
       assert((step == null) == (totalSteps == null));

  final String title;
  final String? subtitle;

  final VoidCallback? onBack;

  final VoidCallback? onClose;

  final int? step;
  final int? totalSteps;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StepHeaderTopRow(onBack: onBack, onClose: onClose, trailing: trailing),
        if (step != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          StepProgress(step: step!, total: totalSteps!),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr(
              'common.step_of',
              args: <String>['$step', '$totalSteps'],
            ),
            style: text.bodySmall?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Semantics(header: true, child: Text(title, style: text.headlineMedium)),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            subtitle!,
            style: text.bodyMedium?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class StepHeaderTopRow extends StatelessWidget {
  const StepHeaderTopRow({super.key, this.onBack, this.onClose, this.trailing});

  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        if (onClose != null)
          GlassIconButton(
            tooltip: context.tr('common.close'),
            icon: const Icon(ActionIcons.x),
            onPressed: onClose,
          )
        else if (onBack != null)
          BackLink(onPressed: onBack!)
        else
          const SizedBox(height: AppSizes.touch),
        if (trailing case final Widget end) ...<Widget>[const Spacer(), end],
      ],
    );
  }
}

class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total});

  final int step;
  final int total;

  static const double _height = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: Row(
        children: <Widget>[
          for (int i = 1; i <= total; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: i < total ? AppSpacing.sm : 0,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_height / 2),
                  child: ColoredBox(
                    color: AppSemanticColors.borderSubtle,
                    child: SizedBox(
                      height: _height,
                      child: i < step
                          ? const ColoredBox(
                              color: AppSemanticColors.textPrimary,
                            )
                          : i == step
                          ? TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: still ? 1 : 0,
                                end: 1,
                              ),
                              duration: AppMotion.menuEnter,
                              curve: AppMotion.easeOutCubic,
                              builder: (BuildContext context, double t, _) =>
                                  FractionallySizedBox(
                                    alignment: AlignmentDirectional.centerStart,
                                    widthFactor: t,
                                    child: const ColoredBox(
                                      color: AppSemanticColors.textPrimary,
                                    ),
                                  ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
