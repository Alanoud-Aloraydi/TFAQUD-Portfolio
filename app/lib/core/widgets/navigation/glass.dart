import 'dart:ui' show ImageFilter;

import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/theme/materials/glass_style.dart';
import 'package:flutter/material.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.borderRadius,
    required this.child,
    this.dense = false,
  });

  final BorderRadius borderRadius;
  final Widget child;

  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final bool highContrast = MediaQuery.highContrastOf(context);
    final bool opaque = GlassPreferences.opaqueOf(context);
    if (opaque) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: AppSemanticColors.surfaceContent,
          border: Border.all(
            color: highContrast ? tokens.glassBorder : tokens.borderControl,
            width: highContrast
                ? AppGlass.contrastEdgeWidth
                : AppGlass.edgeWidth,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(
            highContrast ? AppGlass.contrastEdgeWidth : AppGlass.edgeWidth,
          ),
          child: ClipRRect(borderRadius: borderRadius, child: child),
        ),
      );
    }
    return glassBlurSurface(
      borderRadius: borderRadius,
      dense: dense,
      child: child,
    );
  }
}

List<Widget> glassCapsuleChildren({
  required String label,
  required IconData icon,
  required Widget? leading,
  required VoidCallback? onLeadingPressed,
  required TextTheme text,
}) {
  return <Widget>[
    if (leading != null) ...<Widget>[
      GestureDetector(onTap: onLeadingPressed, child: leading),
      const SizedBox(width: AppSpacing.xs),
    ],
    Flexible(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: text.titleLarge,
      ),
    ),
    const SizedBox(width: AppSpacing.xs),
    Icon(icon, size: AppSizes.iconSmall, color: AppSemanticColors.textPrimary),
  ];
}

Widget glassBlurSurface({
  required BorderRadius borderRadius,
  required bool dense,
  required Widget child,
}) {
  final BorderRadius inner =
      borderRadius -
      const BorderRadius.all(Radius.circular(AppGlass.edgeWidth));

  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: borderRadius,
      boxShadow: AppGlass.shadow,
    ),
    child: ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppGlass.blurSigma,
          sigmaY: AppGlass.blurSigma,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dense
                  ? const <Color>[AppGlass.denseTop, AppGlass.denseBottom]
                  : const <Color>[AppGlass.normalTop, AppGlass.normalBottom],
            ),
            border: Border.all(
              color: AppEffects.subtleEdge,
              width: AppGlass.edgeWidth,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppGlass.edgeWidth),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: inner,
                border: Border.all(
                  color: AppGlass.innerRim,
                  width: AppGlass.rimWidth,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: inner,
                  gradient: const RadialGradient(
                    center: AlignmentDirectional(-0.55, -0.85),
                    radius: 0.9,
                    colors: <Color>[AppGlass.highlight, AppGlass.clear],
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
