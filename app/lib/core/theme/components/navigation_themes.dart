import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract class AppNavigationThemes {
  AppNavigationThemes._();

  static const SystemUiOverlayStyle systemBars = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  static final AppBarThemeData appBar = AppBarThemeData(
    backgroundColor: AppSemanticColors.background,
    foregroundColor: AppSemanticColors.textPrimary,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    systemOverlayStyle: systemBars,
    titleTextStyle: TextStyle(
      fontFamily: AppTextTheme.fontFamily,
      color: AppSemanticColors.textPrimary,
      fontSize: 17,
      height: 28 / 17,
      fontWeight: FontWeight.w600,
    ),
  );
}
