import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

abstract class AppGlass {
  AppGlass._();

  static const Color normalTop = Color(0xE0FFFFFF);
  static const Color normalBottom = Color(0xCCFFFFFF);

  static const Color denseTop = Color(0xF7FFFFFF);
  static const Color denseBottom = Color(0xF2FFFFFF);
  static const Color innerRim = Color(0xD9FFFFFF);
  static const Color clear = Color(0x00FFFFFF);
  static const Color highlight = Color(0x66FFFFFF);
  static const double rimWidth = 1;
  static const double edgeWidth = 0.5;
  static const double contrastEdgeWidth = 1.5;
  static const double segmentInset = 3.5;
  static const double addButtonSize = 56;
  static final Color disabledIcon = AppSemanticColors.textSupporting.withValues(
    alpha: 0.45,
  );
  static final LinearGradient scrollEdge = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      AppSemanticColors.background.withValues(alpha: 0.96),
      AppSemanticColors.background.withValues(alpha: 0.75),
      AppSemanticColors.background.withValues(alpha: 0),
    ],
    stops: const <double>[0, 0.6, 1],
  );

  static List<BoxShadow> tabShadow(Color shadow) => <BoxShadow>[
    BoxShadow(
      color: shadow.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static const double blurSigma = 14;

  static const List<BoxShadow> shadow = <BoxShadow>[
    BoxShadow(color: Color(0x14202734), blurRadius: 16, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x0D202734), blurRadius: 2, offset: Offset(0, 1)),
  ];
}

class GlassPreferences extends InheritedWidget {
  const GlassPreferences({
    super.key,
    required this.reduceTransparency,
    required super.child,
  });

  final bool reduceTransparency;

  static bool opaqueOf(BuildContext context) {
    final settings = context
        .dependOnInheritedWidgetOfExactType<GlassPreferences>();
    return (settings?.reduceTransparency ?? false) ||
        MediaQuery.highContrastOf(context);
  }

  @override
  bool updateShouldNotify(GlassPreferences oldWidget) =>
      reduceTransparency != oldWidget.reduceTransparency;
}
