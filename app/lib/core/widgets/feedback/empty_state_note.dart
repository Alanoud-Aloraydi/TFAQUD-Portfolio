import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

class EmptyStateNote extends StatelessWidget {
  const EmptyStateNote(
    this.message, {
    super.key,
    this.actionLabel,
    this.onAction,
  }) : _fillsSection = false;

  const EmptyStateNote.section(
    this.message, {
    super.key,
    this.actionLabel,
    this.onAction,
  }) : _fillsSection = true;

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool _fillsSection;

  static const double _share = 0.42;
  static const double _least = 240;
  static const double _most = 420;

  @override
  Widget build(BuildContext context) {
    final Widget note = EmptyStateNoteContent(
      message: message,
      fillsSection: _fillsSection,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    if (!_fillsSection) {
      return Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: note,
      );
    }
    final double reserved = (MediaQuery.sizeOf(context).height * _share).clamp(
      _least,
      _most,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: reserved),
      child: Align(alignment: const Alignment(0, -0.25), child: note),
    );
  }
}

class EmptyStateNoteContent extends StatelessWidget {
  const EmptyStateNoteContent({
    super.key,
    required this.message,
    required this.fillsSection,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  final bool fillsSection;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style:
                (fillsSection
                        ? Theme.of(context).textTheme.bodyLarge
                        : Theme.of(context).textTheme.bodySmall)
                    ?.copyWith(color: context.tokens.textSecondary),
          ),
        ),
        if (actionLabel != null && onAction != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(ActionIcons.plus, size: 18),
              label: Text(actionLabel!),
            ),
          ),
      ],
    );
  }
}
