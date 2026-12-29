import 'package:app/core/constants/app_colors.dart';
import 'package:app/core/theme/app_tokens_presets.dart';
import 'package:flutter/material.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.textSecondary,
    required this.focus,
    required this.borderControl,
    required this.success,
    required this.successText,
    required this.warning,
    required this.warningText,
    required this.error,
    required this.errorText,
    required this.infoText,
    required this.glassBorder,
  });

  final Color textSecondary;

  final Color focus;

  final Color borderControl;

  final Color success;
  final Color warning;
  final Color error;

  final Color successText;
  final Color warningText;
  final Color errorText;
  final Color infoText;

  final Color glassBorder;

  static const AppTokens light = appTokensLight;

  static const AppTokens contrast = appTokensContrast;

  @override
  AppTokens copyWith({
    Color? textSecondary,
    Color? focus,
    Color? borderControl,
    Color? success,
    Color? successText,
    Color? warning,
    Color? warningText,
    Color? error,
    Color? errorText,
    Color? infoText,
    Color? glassBorder,
  }) {
    return AppTokens(
      textSecondary: textSecondary ?? this.textSecondary,
      focus: focus ?? this.focus,
      borderControl: borderControl ?? this.borderControl,
      success: success ?? this.success,
      successText: successText ?? this.successText,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      error: error ?? this.error,
      errorText: errorText ?? this.errorText,
      infoText: infoText ?? this.infoText,
      glassBorder: glassBorder ?? this.glassBorder,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return lerpAppTokens(this, other, t);
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}

abstract final class AppSettingsTileColors {
  static const Color doses = AppColors.leaf;
  static const Color measurements = AppColors.honey;
  static const Color appointments = AppColors.slateSoft;
  static const Color onTile = AppColors.inkViolet;
}
