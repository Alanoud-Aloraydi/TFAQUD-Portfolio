import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class InsetChoiceButton extends StatelessWidget {
  const InsetChoiceButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.semanticLabel,
  });

  final String label;
  final VoidCallback onPressed;

  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: spoken(semanticLabel),
      onTap: onPressed,
      excludeSemantics: true,
      child: TextButton(
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label),
            const SizedBox(width: AppSpacing.xs),
            const Icon(ArrowIcons.caretUpDown, size: AppSizes.iconSmall),
          ],
        ),
      ),
    );
  }
}

Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T option) labelOf,
  T? selected,
}) {
  const TextStyle style = TextStyle(fontFamily: AppTextTheme.fontFamily);
  return showCupertinoModalPopup<T>(
    context: context,
    builder: (BuildContext sheetContext) => CupertinoActionSheet(
      title: Text(title, style: style),
      actions: <Widget>[
        for (final T option in options)
          CupertinoActionSheetAction(
            isDefaultAction: option == selected,
            onPressed: () => Navigator.pop(sheetContext, option),
            child: Text(labelOf(option), style: style),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(sheetContext),
        child: Text(sheetContext.tr('common.cancel'), style: style),
      ),
    ),
  );
}
