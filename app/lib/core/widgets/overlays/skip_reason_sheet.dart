import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/forms/labeled_text_field.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

Future<SkipReasonChoice<T>?> showSkipReasonSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required String message,
  required Map<T, String> reasons,
  required T other,
  required String noteLabel,
  required String confirmLabel,
}) => showGlassSheet<SkipReasonChoice<T>>(
  context,
  title: title,
  message: message,
  builder: (_) => SkipReasonBody<T>(
    reasons: reasons,
    other: other,
    noteLabel: noteLabel,
    confirmLabel: confirmLabel,
  ),
);

class SkipReasonBody<T extends Object> extends StatefulWidget {
  const SkipReasonBody({
    super.key,
    required this.reasons,
    required this.other,
    required this.noteLabel,
    required this.confirmLabel,
  });

  final Map<T, String> reasons;
  final T other;
  final String noteLabel;
  final String confirmLabel;

  @override
  State<SkipReasonBody<T>> createState() => _SkipReasonBodyState<T>();
}

class _SkipReasonBodyState<T extends Object> extends State<SkipReasonBody<T>> {
  final TextEditingController _note = TextEditingController();
  T? _reason;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (final MapEntry(key: reason, value: label) in widget.reasons.entries)
        ChoiceRow(
          label: label,
          selected: reason == _reason,
          onTap: () =>
              setState(() => _reason = reason == _reason ? null : reason),
        ),
      if (_reason == widget.other) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        LabeledTextField(
          label: context.tr('common.reason'),
          helperText: widget.noteLabel,
          controller: _note,
          autofocus: true,
          maxLength: 250,
          maxLines: 3,
          onChanged: (_) {},
        ),
      ],
      const SizedBox(height: AppSpacing.lg),
      PillButton(label: widget.confirmLabel, onPressed: _confirm),
    ],
  );

  void _confirm() {
    final String note = _note.text.trim();
    Navigator.pop<SkipReasonChoice<T>>(context, (
      reason: _reason,
      note: _reason == widget.other && note.isNotEmpty ? note : null,
    ));
  }
}

typedef SkipReasonChoice<T> = ({T? reason, String? note});

class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minVerticalPadding: 0,
    contentPadding: const EdgeInsetsDirectional.symmetric(
      horizontal: AppSpacing.sm,
    ),
    onTap: onTap,
    selected: selected,
    title: Text(label),
    trailing: selected
        ? const Icon(ActionIcons.check, color: AppSemanticColors.textPrimary)
        : null,
  );
}
