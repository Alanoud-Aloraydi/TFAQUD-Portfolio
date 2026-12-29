import 'package:app/core/constants/app_colors.dart';
import 'package:flutter/material.dart';

abstract class AppSemanticColors {
  AppSemanticColors._();

  static const Color textPrimary = AppColors.ink;
  static const Color textSupporting = AppColors.slate;

  static const Color surfaceContent = AppColors.surface;

  static const Color background = AppColors.canvas;
  static const Color borderSubtle = AppColors.line;
  static const Color borderControlBase = AppColors.stone;

  static const Color actionPrimary = AppColors.leaf;
  static const Color actionHover = AppColors.leafHover;
  static const Color actionPressed = AppColors.leafPressed;
  static const Color onActionPrimary = AppColors.ink;
  static const Color disabledSurface = AppColors.line;
  static const Color selectedSurface = AppColors.leafTint;

  static const Color surfaceFold = AppColors.leafMist;

  static const Color focusOnAction = AppColors.ink;
  static const Color accentLeaf = AppColors.leaf;

  static const Color accentWarm = AppColors.honey;

  static const Color actionStrong = AppColors.inkViolet;

  static const Color pickerMark = AppColors.success;

  static const Color borderPlan = AppColors.slatePale;

  static const Color surfaceAttention = AppColors.honeyLight;
  static const Color surfaceAttentionGroup = AppColors.cream;
  static const Color borderAttentionGroup = AppColors.creamEdge;
  static const Color borderAttention = AppColors.honeyBorder;
  static const Color doseTrack = AppColors.slatePale;
  static const Color doseDueMarker = AppColors.honeyDeep;
  static const Color statusSuccess = AppColors.success;
  static const Color statusInfo = AppColors.info;

  static const Color chartInk = AppColors.inkViolet;

  static const Color surfaceSuccess = AppColors.successLight;
  static const Color surfaceInfo = AppColors.infoLight;
  static const Color statusWarning = AppColors.warning;
  static const Color statusError = AppColors.error;

  static const Color surfaceDanger = AppColors.errorLight;
  static const Color borderDanger = AppColors.errorBorder;

  static const Color segmentTrack = AppColors.slateMist;

  static const Color onInkSupporting = AppColors.slateSoft;

  static const Color navigationSelected = AppColors.ink;
  static const Color overlayScrim = Color(0x66202734);

  static const Color sheetScrim = Color(0x2E202734);
  static const Color transparent = Colors.transparent;
}
