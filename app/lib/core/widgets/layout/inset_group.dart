import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/theme/materials/surface_style.dart';
import 'package:app/core/widgets/layout/inset_text_line.dart';
import 'package:flutter/material.dart';

class InsetGroup extends StatelessWidget {
  const InsetGroup({
    super.key,
    required this.children,
    this.header,
    this.headerAction,
    this.footer,
  });

  final List<Widget> children;
  final String? header;

  final Widget? headerAction;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ShapeBorder shape = AppSurfaces.cardShape();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (header != null || headerAction != null)
          InsetGroupHeader(header: header, headerAction: headerAction),
        DecoratedBox(
          decoration: AppSurfaces.card(),
          child: Material(
            type: MaterialType.transparency,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < children.length; i++) ...<Widget>[
                  if (i > 0)
                    const Divider(
                      height: AppSizes.divider,
                      indent: AppSpacing.lg,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.inset,
              end: AppSpacing.inset,
              top: AppSpacing.labelGap,
            ),
            child: Text(footer!, style: text.bodySmall),
          ),
      ],
    );
  }
}
