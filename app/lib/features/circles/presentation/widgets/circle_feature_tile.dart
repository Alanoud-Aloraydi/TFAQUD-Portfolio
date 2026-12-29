import 'package:app/core/navigation/routes.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/features/circles/presentation/cubit/create_circle_cubit.dart';
import 'package:app/features/circles/presentation/widgets/circle_feature_tile_content.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CircleFeatureTile extends StatelessWidget {
  const CircleFeatureTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.attention = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  final bool attention;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: spoken('$title، $subtitle'),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: attention
            ? AppSemanticColors.surfaceAttention
            : AppSemanticColors.surfaceContent,
        shape: AppRadius.shape(
          AppRadius.m,
          side: attention
              ? const BorderSide(color: AppSemanticColors.borderAttention)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: CircleFeatureTileContent(
              icon: icon,
              iconColor: iconColor,
              title: title,
              subtitle: subtitle,
              attention: attention,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> createCircleAndOpen(
  BuildContext context,
  CreateCircleCubit cubit, {
  String presetName = '',
}) async {
  // Read before the page leaves the screen
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String notice = context.tr('circles.created_notice');
  final bool created = await cubit.create(presetName: presetName);
  if (!created || !context.mounted) return;
  if (cubit.state.switchToSimplified) {
    context.go(Routes.simplifiedMode);
    return;
  }
  context.go(Routes.circle);
  AppToast.showText(messenger, notice);
}
