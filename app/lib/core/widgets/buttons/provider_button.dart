import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Drawn by the package as Apple asks for its own look
class AppleButton extends StatelessWidget {
  const AppleButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // Its height is fixed so a larger text would be cut
    maxScaleFactor: 1,
    child: SignInWithAppleButton(
      text: context.tr('auth.with_apple'),
      height: AppSizes.button,
      borderRadius: BorderRadius.circular(AppSizes.button / 2),
      onPressed: onPressed,
    ),
  );
}

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      shape: const StadiumBorder(),
      minimumSize: const Size.fromHeight(AppSizes.button),
      backgroundColor: AppSemanticColors.surfaceContent,
      foregroundColor: AppSemanticColors.textPrimary,
      side: const BorderSide(color: AppSemanticColors.borderControlBase),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.sm,
      children: <Widget>[
        Image.asset(
          'assets/images/google.png',
          width: AppSizes.iconSmall,
          height: AppSizes.iconSmall,
          excludeFromSemantics: true,
        ),
        Flexible(child: Text(context.tr('auth.with_google'))),
      ],
    ),
  );
}
