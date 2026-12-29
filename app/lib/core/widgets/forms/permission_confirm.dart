import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

Future<bool> confirmPermission(BuildContext context, String keys) async {
  return await showDialog<bool>(
        context: context,
        useRootNavigator: true,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.tr('${keys}_title')),
          content: Text(dialogContext.tr('${keys}_text')),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(dialogContext.tr('${keys}_cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(dialogContext.tr('${keys}_accept')),
            ),
          ],
        ),
      ) ??
      false;
}

class PermissionDeniedRow extends StatelessWidget {
  const PermissionDeniedRow({super.key, required this.messageKey});

  final String messageKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(
      top: AppSpacing.sm,
      start: AppSpacing.inset,
      end: AppSpacing.inset,
    ),
    child: Text(
      context.tr(messageKey),
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppSemanticColors.statusWarning),
    ),
  );
}
