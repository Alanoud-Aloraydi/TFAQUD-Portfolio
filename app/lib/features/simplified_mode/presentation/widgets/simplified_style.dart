import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

abstract final class SimplifiedStyle {
  static const double page = AppSpacing.space5;
  static const double gap = AppSpacing.lg;
  static const double pad = AppSpacing.space5;
  static const double radius = AppRadius.l;

  static const double touch = 56;

  static const double action = 72;

  static const double answer = 104;

  static const double caption = 18;
  static const double body = 20;
  static const double title = 22;
  static const double headline = 24;
  static const double name = 30;
  static const double display = 32;
  static const double hero = 40;
  static const double time = 44;
  static const double number = 56;

  static TextStyle head(
    double size, {
    Color color = SimplifiedColors.ink,
    double height = 1.25,
  }) => TextStyle(
    fontSize: size,
    fontWeight: AppTextTheme.bold,
    color: color,
    height: height,
  );

  static TextStyle label(double size, {Color color = SimplifiedColors.ink}) =>
      TextStyle(
        fontSize: size,
        fontWeight: AppTextTheme.semibold,
        color: color,
        height: 1.3,
      );

  static TextStyle text(
    double size, {
    Color color = SimplifiedColors.muted,
    FontWeight weight = AppTextTheme.regular,
  }) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color, height: 1.5);
}

abstract final class SimplifiedColors {
  static const Color ink = AppSemanticColors.textPrimary;
  static const Color muted = AppSemanticColors.textSupporting;
  static const Color canvas = AppSemanticColors.background;
  static const Color surface = AppSemanticColors.surfaceContent;
  static const Color line = AppSemanticColors.borderSubtle;
  static const Color control = AppSemanticColors.borderControlBase;
  static const Color accent = AppSemanticColors.actionPrimary;

  static const Color accentStrong = AppSemanticColors.actionStrong;
  static const Color accentTint = AppSemanticColors.selectedSurface;
  static const Color success = AppSemanticColors.statusSuccess;
  static const Color attention = AppSemanticColors.surfaceAttentionGroup;
  static const Color attentionBorder = AppSemanticColors.borderAttentionGroup;
  static const Color attentionEdge = AppSemanticColors.accentWarm;
  static const Color attentionInk = AppSemanticColors.statusWarning;
  static const Color danger = AppSemanticColors.statusError;
  static const Color chip = AppSemanticColors.segmentTrack;
  static const Color disabled = AppSemanticColors.disabledSurface;
  static const Color onDarkMuted = AppSemanticColors.onInkSupporting;
  static const Color clear = AppSemanticColors.transparent;

  static const Color reminderGround = AppSemanticColors.textPrimary;

  static const Color doneGround = AppSemanticColors.selectedSurface;

  static const Color successTint = AppSemanticColors.surfaceSuccess;
}
