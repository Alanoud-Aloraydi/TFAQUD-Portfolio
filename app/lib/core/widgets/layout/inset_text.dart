import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

enum _InsetKind { plain, header, note }

class InsetText extends StatelessWidget {
  const InsetText(this.text, {super.key, this.style, this.textAlign})
    : _kind = _InsetKind.plain;

  const InsetText.header(this.text, {super.key})
    : style = null,
      textAlign = null,
      _kind = _InsetKind.header;

  const InsetText.note(this.text, {super.key, this.style})
    : textAlign = null,
      _kind = _InsetKind.note;

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final _InsetKind _kind;

  @override
  Widget build(BuildContext context) {
    final TextTheme theme = Theme.of(context).textTheme;
    final Color secondary = context.tokens.textSecondary;
    final TextStyle? resolved = switch (_kind) {
      _InsetKind.header => theme.titleSmall?.copyWith(color: secondary),
      _InsetKind.note => style ?? theme.bodySmall?.copyWith(color: secondary),
      _InsetKind.plain => style,
    };
    final Widget label = Text(text, style: resolved, textAlign: textAlign);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
      child: _kind == _InsetKind.header
          ? Semantics(header: true, child: label)
          : label,
    );
  }
}

class InsetRowError extends StatelessWidget {
  const InsetRowError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg + AppSizes.formLabel + AppSpacing.md,
        end: AppSpacing.lg,
        bottom: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            NoticeIcons.warningCircle,
            size: AppSizes.iconSmall,
            color: tokens.error,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: tokens.errorText),
            ),
          ),
        ],
      ),
    );
  }
}
