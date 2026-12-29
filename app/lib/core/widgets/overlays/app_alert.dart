import 'dart:ui' show lerpDouble;

import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

Future<T?> showAppAlert<T>(
  BuildContext context, {
  required String title,
  String? message,
  required List<AppAlertAction<T>> actions,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierLabel: title,
    barrierColor: AppSemanticColors.overlayScrim,
    transitionDuration: AppMotion.alert,
    pageBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) => AppAlert<T>(title: title, message: message, actions: actions),
    transitionBuilder: appAlertTransition,
  );
}

class AppAlert<T> extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.title,
    this.message,
    required this.actions,
  });

  final String title;
  final String? message;
  final List<AppAlertAction<T>> actions;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.alertWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: AppAlertPanel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppAlertText(title: title, message: message),
                  const SizedBox(height: AppSpacing.space5),
                  AppAlertButtons<T>(actions: actions),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget appAlertTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final bool still = MediaQuery.disableAnimationsOf(context);
  return AnimatedBuilder(
    animation: animation,
    builder: (BuildContext context, Widget? child) {
      final bool closing = animation.status == AnimationStatus.reverse;
      final double opacity = AppMotion.easeOut.transform(animation.value);
      if (still) return Opacity(opacity: opacity, child: child);
      final double scale = closing
          ? lerpDouble(AppMotion.alertClosingScale, 1, animation.value)!
          : lerpDouble(
              AppMotion.alertOpeningScale,
              1,
              AppMotion.alertSpring.transform(animation.value),
            )!;
      return Opacity(
        opacity: opacity,
        child: Transform.scale(scale: scale, child: child),
      );
    },
    child: child,
  );
}

class AppAlertPanel extends StatelessWidget {
  const AppAlertPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: AppRadius.shape(AppRadius.xl),
          color: AppSemanticColors.surfaceContent,
          shadows: AppEffects.alertPanelShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: child,
        ),
      ),
    );
  }
}

class AppAlertText extends StatelessWidget {
  const AppAlertText({super.key, required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        children: <Widget>[
          Text(title, textAlign: TextAlign.center, style: text.titleLarge),
          if (message != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(message!, textAlign: TextAlign.center, style: text.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class AppAlertButtons<T> extends StatelessWidget {
  const AppAlertButtons({super.key, required this.actions});

  final List<AppAlertAction<T>> actions;

  static const int _sideBySideLength = 14;

  @override
  Widget build(BuildContext context) {
    final bool sideBySide =
        actions.length == 2 &&
        actions.every(
          (AppAlertAction<T> a) => a.label.length <= _sideBySideLength,
        );
    final List<AppAlertAction<T>> ordered = sideBySide
        ? <AppAlertAction<T>>[
            ...actions.where((AppAlertAction<T> a) => !a.isAction),
            ...actions.where((AppAlertAction<T> a) => a.isAction),
          ]
        : <AppAlertAction<T>>[
            ...actions.where((AppAlertAction<T> a) => a.isAction),
            ...actions.where((AppAlertAction<T> a) => !a.isAction),
          ];
    final List<Widget> buttons = <Widget>[
      for (final AppAlertAction<T> action in ordered)
        AppAlertButton<T>(action: action),
    ];
    if (sideBySide) {
      return Row(
        children: <Widget>[
          Expanded(child: buttons[0]),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: buttons[1]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < buttons.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          buttons[i],
        ],
      ],
    );
  }
}

class AppAlertButton<T> extends StatelessWidget {
  const AppAlertButton({super.key, required this.action});

  final AppAlertAction<T> action;

  @override
  Widget build(BuildContext context) {
    final Widget label = Text(action.label, textAlign: TextAlign.center);
    void tap() => Navigator.of(context).pop(action.value);
    const Size size = Size.fromHeight(AppSizes.compactButton);
    if (action.primary && !action.destructive) {
      return FilledButton(
        onPressed: tap,
        style: FilledButton.styleFrom(minimumSize: size),
        child: label,
      );
    }
    return FilledButton(
      onPressed: tap,
      style:
          FilledButton.styleFrom(
            minimumSize: size,
            backgroundColor: AppSemanticColors.borderSubtle,
            foregroundColor: action.destructive
                ? context.tokens.errorText
                : AppSemanticColors.textPrimary,
          ).copyWith(
            overlayColor: const WidgetStatePropertyAll<Color>(
              AppEffects.interactionOverlay,
            ),
          ),
      child: label,
    );
  }
}

class AppAlertAction<T> {
  const AppAlertAction({
    required this.label,
    this.value,
    this.primary = false,
    this.destructive = false,
  });

  final String label;

  final T? value;

  final bool primary;

  final bool destructive;

  bool get isAction => primary || destructive;
}
