import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

class LargeTitle extends StatelessWidget {
  const LargeTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleTrailing,
  });

  final String title;
  final String? subtitle;

  final Widget? subtitleTrailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(header: true, child: Text(title, style: text.displaySmall)),
          if (subtitle != null && subtitleTrailing == null)
            Text(subtitle!, style: text.bodySmall),
          if (subtitleTrailing case final Widget trailing)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: <Widget>[
                if (subtitle != null) Text(subtitle!, style: text.bodySmall),
                trailing,
              ],
            ),
        ],
      ),
    );
  }
}
