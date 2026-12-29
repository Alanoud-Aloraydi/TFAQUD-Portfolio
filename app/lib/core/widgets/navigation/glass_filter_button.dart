import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/widgets/navigation/glass.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class GlassFilterButton extends StatelessWidget {
  const GlassFilterButton({
    super.key,
    required this.label,
    required this.active,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final VoidCallback onPressed;

  static const Widget mark = Icon(
    CupertinoIcons.slider_horizontal_3,
    size: AppSizes.icon,
    color: AppSemanticColors.textPrimary,
  );

  @override
  Widget build(BuildContext context) {
    final Widget face = Material(
      color: active
          ? AppSemanticColors.actionPrimary
          : AppSemanticColors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: const Center(child: mark),
      ),
    );
    return Semantics(
      button: true,
      selected: active,
      label: spoken('${context.tr('history.filter')}: $label'),
      onTap: onPressed,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: AppSizes.touch,
        child: active
            ? face
            : GlassSurface(
                borderRadius: BorderRadius.circular(AppSizes.touch / 2),
                child: face,
              ),
      ),
    );
  }
}
