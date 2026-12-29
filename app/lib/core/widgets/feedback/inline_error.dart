import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class InlineError extends StatelessWidget {
  const InlineError({super.key, required this.messageKey});

  final String messageKey;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            NoticeIcons.warningCircle,
            size: AppSizes.iconSmall,
            color: AppSemanticColors.statusError,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              context.tr(messageKey),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.tokens.errorText),
            ),
          ),
        ],
      ),
    );
  }
}
