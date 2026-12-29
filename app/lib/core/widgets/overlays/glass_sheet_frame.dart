import 'dart:math' as math;

import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/navigation/glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// The panel of a sheet which a drag down from anywhere on it closes
class GlassSheetFrame extends StatefulWidget {
  const GlassSheetFrame({
    super.key,
    required this.title,
    this.message,
    required this.child,
  });

  final String title;
  final String? message;
  final Widget child;

  @override
  State<GlassSheetFrame> createState() => _GlassSheetFrameState();
}

class _GlassSheetFrameState extends State<GlassSheetFrame>
    with SingleTickerProviderStateMixin {
  // How far or how fast a pull closes the sheet
  static const double _closeAt = 120;
  static const double _flick = 800;

  final ScrollController _scroll = ScrollController();
  late final AnimationController _back;
  VelocityTracker? _tracker;
  int? _pointer;

  double _pull = 0;
  double _from = 0;

  // The content stays where it is while the panel is pulled
  late final ScrollPhysics _physics = _HeldWhilePulled(() => _pull > 0);

  @override
  void initState() {
    super.initState();
    _back = AnimationController(vsync: this, duration: AppMotion.contentExit)
      ..addListener(() => setState(() => _pull = _from * (1 - _back.value)));
  }

  @override
  void dispose() {
    _back.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // A list or a wheel inside the sheet keeps its own drag
  bool get _canPull =>
      _scroll.hasClients &&
      _scroll.position.isScrollingNotifier.value &&
      _scroll.offset <= 0;

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _back.stop();
    _tracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _tracker?.addPosition(event.timeStamp, event.position);
    final double dy = event.delta.dy;
    if (_pull > 0) {
      setState(() => _pull = (_pull + dy).clamp(0, double.infinity));
    } else if (dy > 0 && dy > event.delta.dx.abs() && _canPull) {
      setState(() => _pull = dy);
    }
  }

  void _up(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    final double speed = event is PointerUpEvent
        ? _tracker?.getVelocity().pixelsPerSecond.dy ?? 0
        : 0;
    _tracker = null;
    if (_pull <= 0) return;
    if (_pull > _closeAt || speed > _flick) {
      Navigator.of(context).maybePop();
      return;
    }
    _from = _pull;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _pull = 0);
    } else {
      _back.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, _pull),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm + glassSheetBottomInset(MediaQuery.of(context)),
        ),
        child: GlassSurface(
          dense: true,
          borderRadius: BorderRadius.circular(AppRadius.l),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                GlassSheetHeader(title: widget.title, message: widget.message),
                Flexible(
                  child: Listener(
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _up,
                    onPointerCancel: _up,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      physics: _physics,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: widget.child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeldWhilePulled extends ScrollPhysics {
  const _HeldWhilePulled(this.isPulled, {super.parent});

  final bool Function() isPulled;

  @override
  _HeldWhilePulled applyTo(ScrollPhysics? ancestor) =>
      _HeldWhilePulled(isPulled, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      isPulled() ? 0 : super.applyPhysicsToUserOffset(position, offset);

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) => isPulled() ? null : super.createBallisticSimulation(position, velocity);
}

class GlassSheetHeader extends StatelessWidget {
  const GlassSheetHeader({super.key, required this.title, this.message});

  final String title;
  final String? message;

  static const double _handleWidth = 36;
  static const double _handleHeight = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: _handleWidth,
              height: _handleHeight,
              decoration: ShapeDecoration(
                color: AppSemanticColors.textPrimary.withValues(alpha: 0.25),
                shape: const StadiumBorder(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: text.titleLarge,
            ),
          ),
          if (message != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                color: AppSemanticColors.textSupporting,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The keyboard or the navigation bar the sheet floats above
double glassSheetBottomInset(MediaQueryData media) =>
    math.max(media.viewInsets.bottom, media.viewPadding.bottom);
