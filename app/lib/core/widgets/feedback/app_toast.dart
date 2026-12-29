import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

enum ToastKind { success, error }

abstract class AppToast {
  AppToast._();

  static void show(
    BuildContext context,
    String messageKey, {
    ToastKind kind = ToastKind.success,
  }) => showText(
    ScaffoldMessenger.of(context),
    context.tr(messageKey),
    kind: kind,
  );

  static void showText(
    ScaffoldMessengerState messenger,
    String message, {
    ToastKind kind = ToastKind.success,
    VoidCallback? onVisible,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: _ToastBody(message, kind), onVisible: onVisible),
      );
  }
}

class _ToastBody extends StatelessWidget {
  const _ToastBody(this.message, this.kind);

  final String message;
  final ToastKind kind;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Icon(
        kind == ToastKind.success
            ? Icons.check_circle_outline
            : Icons.error_outline,
        size: AppSizes.iconSmall,
        color: AppSemanticColors.surfaceContent,
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(child: Text(message)),
    ],
  );
}
