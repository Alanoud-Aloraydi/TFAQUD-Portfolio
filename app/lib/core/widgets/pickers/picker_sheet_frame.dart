import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:flutter/cupertino.dart';

class PickerSheetFrame extends StatelessWidget {
  const PickerSheetFrame({
    super.key,
    required this.confirmLabel,
    required this.onConfirm,
    required this.child,
  });

  final String confirmLabel;

  final VoidCallback? onConfirm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        child,
        const SizedBox(height: AppSpacing.lg),
        PillButton(label: confirmLabel, onPressed: onConfirm),
      ],
    );
  }
}

enum WheelPosition { first, middle, last }

abstract class PickerWheelStyle {
  PickerWheelStyle._();

  static const double itemExtent = AppSizes.touch;

  static const TextStyle text = AppTextTheme.picker;

  static Widget overlay(WheelPosition position) {
    return CupertinoPickerDefaultSelectionOverlay(
      capStartEdge: position == WheelPosition.first,
      capEndEdge: position == WheelPosition.last,
    );
  }

  static Widget item(String label) {
    return Center(child: Text(label, style: text, maxLines: 1));
  }
}
