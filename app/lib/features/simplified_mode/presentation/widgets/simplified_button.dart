import 'package:app/core/theme/components/task_button_role.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:flutter/material.dart';

class SimplifiedButton extends StatelessWidget {
  const SimplifiedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = SimplifiedButtonTone.primary,
    this.icon,
  });

  final String label;

  final VoidCallback? onPressed;
  final SimplifiedButtonTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color text, BorderSide side) = tone.paint;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(SimplifiedStyle.action),
          backgroundColor: fill,
          foregroundColor: text,
          disabledBackgroundColor: SimplifiedColors.disabled,
          shape: StadiumBorder(side: side),
          padding: const EdgeInsets.symmetric(
            horizontal: SimplifiedStyle.pad,
            vertical: 12,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 28),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: SimplifiedStyle.head(SimplifiedStyle.title, color: text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum SimplifiedButtonTone {
  primary,
  leaf,
  secondary,
  danger,
  dark,
  quiet,
  answer(TaskButtonRole.answer),
  later(TaskButtonRole.later),
  skip(TaskButtonRole.skip);

  const SimplifiedButtonTone([this.role]);

  final TaskButtonRole? role;

  (Color, Color, BorderSide) get paint {
    if (role case final TaskButtonRole role) {
      return (role.fill, role.ink, BorderSide.none);
    }
    return switch (this) {
      primary => (
        SimplifiedColors.accentStrong,
        SimplifiedColors.surface,
        BorderSide.none,
      ),
      leaf => (SimplifiedColors.accent, SimplifiedColors.ink, BorderSide.none),
      secondary => (
        SimplifiedColors.surface,
        SimplifiedColors.ink,
        const BorderSide(color: SimplifiedColors.control, width: 2),
      ),
      danger => (
        SimplifiedColors.danger,
        SimplifiedColors.surface,
        BorderSide.none,
      ),
      dark => (SimplifiedColors.ink, SimplifiedColors.surface, BorderSide.none),
      _ => (SimplifiedColors.chip, SimplifiedColors.ink, BorderSide.none),
    };
  }
}
