import 'dart:async';

import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/widgets/feedback/tap_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

class FocusMark extends StatefulWidget {
  const FocusMark({
    super.key,
    required this.itemKey,
    required this.radius,
    required this.child,
    this.inset = EdgeInsets.zero,
  });

  final String itemKey;

  final double radius;
  final EdgeInsetsGeometry inset;
  final Widget child;

  @override
  State<FocusMark> createState() => _FocusMarkState();
}

class _FocusMarkState extends State<FocusMark> {
  Timer? _timer;
  bool _lit = false;

  @override
  void initState() {
    super.initState();
    TapFocus.instance.addListener(_check);
    _check();
  }

  @override
  void didUpdateWidget(FocusMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    _check();
  }

  @override
  void dispose() {
    TapFocus.instance.removeListener(_check);
    _timer?.cancel();
    super.dispose();
  }

  void _check() {
    if (!TapFocus.instance.claim(widget.itemKey)) return;
    _timer?.cancel();
    _timer = Timer(AppMotion.contentEnter, () => unawaited(_bring()));
  }

  Future<void> _bring() async {
    if (!mounted) return;
    final bool still = MediaQuery.disableAnimationsOf(context);
    await Scrollable.ensureVisible(
      context,
      alignment: 0.4,
      duration: still ? Duration.zero : AppMotion.formScroll,
      curve: AppMotion.easeOutCubic,
    );
    if (!mounted) return;
    setState(() => _lit = true);
    _timer = Timer(AppMotion.tapHighlight, () {
      if (mounted) setState(() => _lit = false);
    });
  }

  @override
  Widget build(BuildContext context) => FocusHighlight(
    shown: _lit,
    radius: widget.radius,
    inset: widget.inset,
    child: widget.child,
  );
}

class FocusHighlight extends StatelessWidget {
  const FocusHighlight({
    super.key,
    required this.shown,
    required this.radius,
    required this.inset,
    required this.child,
  });

  final bool shown;
  final double radius;
  final EdgeInsetsGeometry inset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: Padding(
              padding: inset,
              child: AnimatedContainer(
                duration: still
                    ? Duration.zero
                    : (shown
                          ? AppMotion.fieldFeedback
                          : AppMotion.tapHighlightFade),
                curve: AppMotion.easeOut,
                decoration: ShapeDecoration(
                  color: AppSemanticColors.actionPrimary.withValues(
                    alpha: shown ? 0.55 : 0,
                  ),
                  shape: AppRadius.shape(radius),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
