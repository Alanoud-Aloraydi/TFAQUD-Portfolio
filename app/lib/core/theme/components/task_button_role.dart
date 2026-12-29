import 'package:app/core/constants/app_colors.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

enum TaskButtonRole {
  answer(AppColors.leaf, AppColors.ink),

  later(AppColors.honey, AppColors.ink),

  skip(AppColors.slateMist, AppColors.slate);

  const TaskButtonRole(this.fill, this.ink);

  final Color fill;
  final Color ink;

  double get height => this == answer ? AppSizes.buttonAnswer : AppSizes.button;

  static const TextStyle _words = TextStyle(
    fontFamily: AppTextTheme.fontFamily,
    fontSize: 15,
    height: 24 / 15,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle _answerWords = TextStyle(
    fontFamily: AppTextTheme.fontFamily,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
  );

  ButtonStyle get style => OutlinedButton.styleFrom(
    minimumSize: Size(0, height),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    shape: const StadiumBorder(),
    backgroundColor: fill,
    foregroundColor: ink,
    side: BorderSide.none,
    textStyle: this == answer ? _answerWords : _words,
  );
}
