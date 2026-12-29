import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:flutter/material.dart';

abstract class AppTextTheme {
  AppTextTheme._();

  static const String fontFamily = 'IBMPlexSansArabic';

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  static const TextStyle picker = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w400,
    color: AppSemanticColors.textPrimary,
  );

  static TextTheme build({Color secondary = AppSemanticColors.textSupporting}) {
    return buildAppTextScale(secondary: secondary);
  }

  static final TextTheme textTheme = build();
}

TextStyle _style(
  double size,
  double lineHeight,
  FontWeight weight,
  Color color,
) {
  return TextStyle(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

TextTheme buildAppTextScale({
  Color secondary = AppSemanticColors.textSupporting,
}) {
  return TextTheme(
    displaySmall: _style(
      34,
      48,
      FontWeight.w700,
      AppSemanticColors.textPrimary,
    ),
    headlineLarge: _style(
      22,
      32,
      FontWeight.w700,
      AppSemanticColors.textPrimary,
    ),
    headlineMedium: _style(
      22,
      32,
      FontWeight.w700,
      AppSemanticColors.textPrimary,
    ),
    headlineSmall: _style(
      22,
      32,
      FontWeight.w600,
      AppSemanticColors.textPrimary,
    ),
    titleLarge: _style(17, 28, FontWeight.w600, AppSemanticColors.textPrimary),
    titleMedium: _style(17, 28, FontWeight.w600, AppSemanticColors.textPrimary),
    titleSmall: _style(15, 24, FontWeight.w600, AppSemanticColors.textPrimary),
    bodyLarge: _style(17, 28, FontWeight.w400, AppSemanticColors.textPrimary),
    bodyMedium: _style(15, 24, FontWeight.w400, secondary),
    bodySmall: _style(13, 20, FontWeight.w400, secondary),
    labelLarge: _style(17, 28, FontWeight.w600, AppSemanticColors.textPrimary),
    labelMedium: _style(13, 20, FontWeight.w600, AppSemanticColors.textPrimary),
    labelSmall: _style(13, 20, FontWeight.w500, secondary),
  );
}
