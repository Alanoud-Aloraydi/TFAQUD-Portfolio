import 'package:app/core/widgets/overlays/glass_menu_layout.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class GlassMenuItem<T> {
  const GlassMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.selected = false,
  });

  final T value;
  final String label;

  final IconData? icon;

  final bool selected;
}

Future<T?> showGlassMenu<T>({
  required BuildContext anchorContext,
  required List<List<GlassMenuItem<T>>> sections,
  required String semanticLabel,
  Widget? anchorContent,
}) async {
  final NavigatorState navigator = Navigator.of(anchorContext);
  final RenderObject? anchorObject = anchorContext.findRenderObject();
  final RenderObject? overlayObject = navigator.overlay?.context
      .findRenderObject();
  if (anchorObject is! RenderBox ||
      overlayObject is! RenderBox ||
      !anchorObject.attached) {
    return null;
  }
  final Rect anchor =
      anchorObject.localToGlobal(Offset.zero, ancestor: overlayObject) &
      anchorObject.size;
  HapticFeedback.selectionClick();
  final Object? picked = await navigator.push<Object?>(
    GlassMenuRoute(
      anchor: anchor,
      semanticLabel: semanticLabel,
      anchorContent: anchorContent,
      sections: <List<GlassMenuEntry>>[
        for (final List<GlassMenuItem<T>> section in sections)
          <GlassMenuEntry>[
            for (final GlassMenuItem<T> item in section)
              GlassMenuEntry(
                value: item.value,
                label: item.label,
                icon: item.icon,
                selected: item.selected,
              ),
          ],
      ],
    ),
  );
  return picked is T ? picked : null;
}
