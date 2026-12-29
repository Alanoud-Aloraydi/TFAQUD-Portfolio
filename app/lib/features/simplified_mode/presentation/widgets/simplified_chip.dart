import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_task_mark.dart';
import 'package:flutter/material.dart';

class SimplifiedChip extends StatelessWidget {
  const SimplifiedChip(
    this.text, {
    super.key,
    this.selected = false,
    this.onDark = false,
    this.onTap,
  });

  final String text;
  final bool selected;
  final bool onDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool choice = onTap != null;
    final Color fill = simplifiedChipFill(
      onDark: onDark,
      selected: selected,
      choice: choice,
    );
    final Widget body = Container(
      constraints: choice
          ? const BoxConstraints(minHeight: SimplifiedStyle.touch)
          : null,
      alignment: choice ? Alignment.center : null,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(26),
        border: choice
            ? Border.all(color: SimplifiedColors.control, width: 1.5)
            : null,
      ),
      child: SimplifiedChipLabel(text, selected: selected, onDark: onDark),
    );
    if (!choice) return body;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: body,
      ),
    );
  }
}

Color simplifiedChipFill({
  required bool onDark,
  required bool selected,
  required bool choice,
}) => onDark
    ? SimplifiedColors.surface.withValues(alpha: .14)
    : selected
    ? SimplifiedColors.accentTint
    : choice
    ? SimplifiedColors.clear
    : SimplifiedColors.chip;
