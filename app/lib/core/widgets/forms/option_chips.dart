import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

class ChipOption {
  const ChipOption(this.code, this.label);

  final String code;
  final String label;
}

class OptionChips extends StatelessWidget {
  const OptionChips({
    super.key,
    required this.options,
    required this.isSelected,
    required this.onTap,
  });

  final List<ChipOption> options;
  final bool Function(String code) isSelected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final ChipOption option in options)
          FilterChip(
            label: Text(option.label),
            selected: isSelected(option.code),
            onSelected: (_) => onTap(option.code),
          ),
      ],
    );
  }
}
