import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class EditAction extends StatelessWidget {
  const EditAction({
    super.key,
    required this.onPressed,
    required this.tooltip,
    this.compact = false,
  });

  const EditAction.pen({
    super.key,
    required this.onPressed,
    required this.tooltip,
  }) : compact = true;

  final VoidCallback onPressed;

  final String tooltip;

  final bool compact;

  static const double _roomForWord = 112;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: spoken(tooltip),
    excludeSemantics: true,
    onTap: onPressed,
    child: compact ? _pen(context) : _adaptive(context),
  );

  Widget _adaptive(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints room) {
      final bool enlarged = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      final bool fits =
          !room.maxWidth.isFinite || room.maxWidth >= _roomForWord;
      return !enlarged && fits ? _chip(context) : _pen(context);
    },
  );

  Widget _chip(BuildContext context) => ActionChip(
    avatar: const Icon(
      ActionIcons.pencil,
      size: AppSizes.iconSmall,
      color: AppSemanticColors.textPrimary,
    ),
    label: Text(context.tr('common.edit')),
    tooltip: tooltip,
    backgroundColor: AppSemanticColors.selectedSurface,
    side: BorderSide.none,
    onPressed: onPressed,
  );

  Widget _pen(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: tooltip,
    padding: const EdgeInsets.all(AppSpacing.xs),
    color: AppSemanticColors.textPrimary,
    icon: const Icon(ActionIcons.pencil, size: AppSizes.iconSmall),
  );
}
