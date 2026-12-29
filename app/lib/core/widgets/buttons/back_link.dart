import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(ArrowIcons.back, size: AppSizes.iconSmall),
        label: Text(context.tr('common.back')),
        style: TextButton.styleFrom(
          foregroundColor: AppSemanticColors.textPrimary,
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
        ),
      ),
    );
  }
}
