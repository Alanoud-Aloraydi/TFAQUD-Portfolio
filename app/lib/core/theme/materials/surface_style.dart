import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:flutter/material.dart';

abstract class AppSurfaces {
  AppSurfaces._();

  static const BorderSide edge = BorderSide(
    color: AppSemanticColors.borderSubtle,
  );

  static ShapeBorder cardShape([double radius = AppRadius.card]) =>
      AppRadius.shape(radius, side: edge);

  static ShapeDecoration card([double radius = AppRadius.card]) =>
      ShapeDecoration(
        color: AppSemanticColors.surfaceContent,
        shape: cardShape(radius),
      );

  static const List<BoxShadow> floatShadow = <BoxShadow>[
    BoxShadow(color: Color(0x14202734), blurRadius: 24, offset: Offset(0, 8)),
  ];
}
