import 'dart:async';

import 'package:app/core/navigation/routes.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/utils/text_limits.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_dark_choice.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_done_message.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_recent_readings.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SimplifiedSkipScreen extends StatelessWidget {
  const SimplifiedSkipScreen({super.key, required this.task});

  final TodayTask task;

  Future<void> _skip(
    BuildContext context,
    DoseSkipReason reason,
    String? note,
  ) async {
    final SimplifiedModeCubit cubit = context.read<SimplifiedModeCubit>();
    final DoseOccurrence dose = task.dose!;
    final bool saved = await cubit.skipDose(dose, reason, note: note);
    if (!saved || !context.mounted) return;
    context.pushReplacement(
      Routes.simplifiedDone,
      extra: SimplifiedDoneMessage.doseSkipped(dose.name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool saving = context.select<SimplifiedModeCubit, bool>(
      (SimplifiedModeCubit cubit) => cubit.state.saving,
    );
    return SimplifiedDarkPage(
      actions: SimplifiedDarkOutlineButton(
        label: context.tr('simplified_mode.back'),
        onPressed: () => context.canPop()
            ? context.pop()
            : context.go(Routes.simplifiedMode),
      ),
      child: SimplifiedSkipBody(
        name: task.dose!.name,
        saving: saving,
        onReason: (DoseSkipReason reason, String? note) =>
            unawaited(_skip(context, reason, note)),
      ),
    );
  }
}

class SimplifiedSkipBody extends StatefulWidget {
  const SimplifiedSkipBody({
    super.key,
    required this.name,
    required this.saving,
    required this.onReason,
  });

  final String name;
  final bool saving;

  final void Function(DoseSkipReason reason, String? note) onReason;

  @override
  State<SimplifiedSkipBody> createState() => _SimplifiedSkipBodyState();
}

class _SimplifiedSkipBodyState extends State<SimplifiedSkipBody> {
  final TextEditingController _note = TextEditingController();
  bool _writing = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final String note = _note.text.trim();
    widget.onReason(DoseSkipReason.other, note.isEmpty ? null : note);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      simplifiedSkipQuestion(context, widget.name),
      const SizedBox(height: 28),
      if (_writing)
        ...simplifiedSkipOther(
          context,
          note: _note,
          onSave: widget.saving ? null : _save,
        )
      else
        ...simplifiedSkipReasons(
          context,
          saving: widget.saving,
          onReason: (DoseSkipReason reason) => widget.onReason(reason, null),
          onOther: () => setState(() => _writing = true),
        ),
    ],
  );
}

Widget simplifiedSkipQuestion(BuildContext context, String name) =>
    MergeSemantics(
      child: Column(
        children: <Widget>[
          Text(
            context.tr('simplified_mode.skip_question'),
            textAlign: TextAlign.center,
            style: SimplifiedStyle.head(
              SimplifiedStyle.display,
              color: SimplifiedColors.surface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            textAlign: TextAlign.center,
            style: SimplifiedStyle.text(
              SimplifiedStyle.title,
              color: SimplifiedColors.onDarkMuted,
            ),
          ),
        ],
      ),
    );

List<Widget> simplifiedSkipOther(
  BuildContext context, {
  required TextEditingController note,
  required VoidCallback? onSave,
}) {
  final OutlineInputBorder border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: const BorderSide(color: SimplifiedColors.ink, width: 2),
  );
  return <Widget>[
    TextField(
      controller: note,
      autofocus: true,
      minLines: 2,
      maxLines: 4,
      maxLength: 250,
      inputFormatters: const [CodePointLengthFormatter(250)],
      style: SimplifiedStyle.text(
        SimplifiedStyle.body,
        color: SimplifiedColors.ink,
        weight: AppTextTheme.medium,
      ),
      decoration: InputDecoration(
        hintText: context.tr('simplified_mode.skip_other_hint'),
        filled: true,
        fillColor: SimplifiedColors.surface,
        contentPadding: const EdgeInsets.all(18),
        border: border,
        enabledBorder: border,
      ),
    ),
    const SizedBox(height: 12),
    SimplifiedDarkChoice(
      label: context.tr('simplified_mode.skip_save'),
      onTap: onSave,
    ),
  ];
}

const Map<String, DoseSkipReason> _reasons = <String, DoseSkipReason>{
  'simplified_mode.skip_forgotten': DoseSkipReason.forgotten,
  'simplified_mode.skip_unavailable': DoseSkipReason.unavailable,
  'simplified_mode.skip_side_effects': DoseSkipReason.sideEffects,
};

List<Widget> simplifiedSkipReasons(
  BuildContext context, {
  required bool saving,
  required void Function(DoseSkipReason reason) onReason,
  required VoidCallback onOther,
}) {
  Widget choice(String key, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SimplifiedDarkChoice(
      label: context.tr(key),
      onTap: saving ? null : onTap,
    ),
  );
  return <Widget>[
    for (final MapEntry<String, DoseSkipReason> reason in _reasons.entries)
      choice(reason.key, () => onReason(reason.value)),
    choice('simplified_mode.skip_other', onOther),
  ];
}
