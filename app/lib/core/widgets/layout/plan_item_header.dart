import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

class PlanItemHeader extends StatelessWidget {
  const PlanItemHeader({
    super.key,
    required this.leading,
    required this.title,
    required this.status,
    this.subtitle,
    this.edit,
  });

  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget status;
  final Widget? edit;

  @override
  Widget build(BuildContext context) {
    final bool stacked =
        MediaQuery.textScalerOf(context).scale(1) >
        AppItemCard.stackedTextScale;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppItemCard.touch),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(child: leading),
          const SizedBox(width: AppItemCard.gap),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[title, ?subtitle, if (stacked) status],
              ),
            ),
          ),
          ?edit,
          if (!stacked) status,
        ],
      ),
    );
  }
}
