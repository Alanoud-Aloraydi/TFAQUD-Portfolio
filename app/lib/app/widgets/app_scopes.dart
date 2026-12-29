import 'package:app/app/widgets/app_dependencies.dart';

import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/app/services/app_accessibility.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:app/core/theme/components/navigation_themes.dart';
import 'package:app/core/theme/materials/glass_style.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/core/widgets/calendar_scope.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

class AppScopes extends StatelessWidget {
  const AppScopes({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppNavigationThemes.systemBars,
      child: AppDependencies(
        child: ValueListenableBuilder<bool>(
          valueListenable: AppAccessibility.reduceTransparency,
          builder: (context, reduceTransparency, _) => GlassPreferences(
            reduceTransparency: reduceTransparency,
            child: ValueListenableBuilder(
              valueListenable: GetIt.I<ShownCircleClock>(),
              builder: (context, clock, _) => PatientClockScope(
                clock: clock,
                child: CalendarScope(
                  child: PushSetupCheck(
                    push: GetIt.I<RemotePush>(),
                    navigatorKey: AppRouter.router.routerDelegate.navigatorKey,
                    child: KeyboardDismissOnTap(child: child),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A number pad has no return key so the keyboard would stay open
class KeyboardDismissOnTap extends StatelessWidget {
  const KeyboardDismissOnTap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: <Type, Action<Intent>>{
        EditableTextTapOutsideIntent:
            CallbackAction<EditableTextTapOutsideIntent>(
              onInvoke: (EditableTextTapOutsideIntent intent) {
                intent.focusNode.unfocus();
                return null;
              },
            ),
      },
      child: child,
    );
  }
}

class PushSetupCheck extends StatefulWidget {
  const PushSetupCheck({
    super.key,
    required this.push,
    required this.navigatorKey,
    required this.child,
    this.enabled = kDebugMode,
  });

  final RemotePush push;

  final GlobalKey<NavigatorState> navigatorKey;

  final Widget child;

  final bool enabled;

  @override
  State<PushSetupCheck> createState() => _PushSetupCheckState();
}

class _PushSetupCheckState extends State<PushSetupCheck> {
  /// OneSignal holds its observers weakly and a local one would be gone before it is called
  late final RemotePushObserver _observer = _check;

  bool _shown = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    widget.push.addSubscriptionObserver(_observer);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _check(widget.push.subscriptionId),
    );
  }

  @override
  void dispose() {
    widget.push.removeSubscriptionObserver(_observer);
    super.dispose();
  }

  void _check(String? subscriptionId) {
    if (_shown || !mounted || !isRegisteredSubscription(subscriptionId)) {
      return;
    }
    final BuildContext? context = widget.navigatorKey.currentContext;
    if (context == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _check(subscriptionId),
      );
      return;
    }
    _shown = true;
    final Future<void> shown = showCupertinoDialog<void>(
      context: context,
      builder: (_) => PushSetupDialog(push: widget.push),
    );
    unawaited(shown);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class PushSetupDialog extends StatelessWidget {
  const PushSetupDialog({super.key, required this.push});

  final RemotePush push;

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Your OneSignal SDK integration is complete!'),
      content: const Text(
        'You can now send Push Notifications & In-App Messages through '
        'OneSignal. Tap below to enable push notifications.',
      ),
      actions: <Widget>[
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () {
            Navigator.of(context).pop();
            unawaited(push.requestPermission());
          },
          child: const Text('Got it'),
        ),
      ],
    );
  }
}
