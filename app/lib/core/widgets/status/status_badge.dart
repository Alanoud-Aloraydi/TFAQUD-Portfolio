import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/widgets/feedback/status_pill.dart';
import 'package:flutter/material.dart';

enum StatusTone { neutral, info, success, attention, danger, muted, onDark }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.text,
    required this.tone,
    this.icon,
    this.trailing,
  });

  final String text;
  final StatusTone tone;
  final IconData? icon;

  final IconData? trailing;

  static Color fill(StatusTone tone) => switch (tone) {
    StatusTone.neutral => AppSemanticColors.segmentTrack,
    StatusTone.info => AppSemanticColors.surfaceInfo,
    StatusTone.success => AppSemanticColors.surfaceSuccess,
    StatusTone.attention => AppSemanticColors.surfaceAttention,
    StatusTone.danger => AppSemanticColors.surfaceDanger,
    StatusTone.muted => AppSemanticColors.surfaceContent,
    StatusTone.onDark => AppSemanticColors.surfaceContent.withValues(
      alpha: 0.14,
    ),
  };

  static Color ink(BuildContext context, StatusTone tone) => switch (tone) {
    StatusTone.neutral || StatusTone.muted => context.tokens.textSecondary,
    StatusTone.info => context.tokens.infoText,
    StatusTone.success => context.tokens.successText,
    StatusTone.attention => context.tokens.warningText,
    StatusTone.danger => context.tokens.errorText,
    StatusTone.onDark => AppSemanticColors.surfaceContent,
  };

  @override
  Widget build(BuildContext context) => StatusPill(
    text: text,
    icon: icon,
    trailing: trailing,
    background: fill(tone),
    foreground: ink(context, tone),
    border: tone == StatusTone.muted ? AppSemanticColors.borderSubtle : null,
  );
}
