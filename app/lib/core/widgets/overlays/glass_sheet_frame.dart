import 'dart:math' as math;

import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/navigation/glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// The glass panel of a sheet: the header on top and, under it, [child] in a
/// scroll view.
///
/// The sheet comes down from anywhere on it, as an iOS sheet does. A short
/// sheet already does: nothing in it scrolls, so the bottom sheet's own drag
/// takes the finger. A tall one scrolls, and its scroll view would take the
/// finger instead, so once it is at its top a drag down moves the whole
/// panel here: let go far or fast enough and the sheet closes, near and it
/// goes back, as the photo viewer does ([PhotoViewerDrag]).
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
  /// How far a pull closes the sheet, and how fast a flick down does.
  static const double _closeAt = 120;
  static const double _flick = 800;

  final ScrollController _scroll = ScrollController();
  late final AnimationController _back;
  VelocityTracker? _tracker;
  int? _pointer;

  /// How far the panel is pulled down from its place.
  double _pull = 0;
  double _from = 0;

  /// While the panel is pulled, the content stays where it is.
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

  /// Whether the content is taller than the sheet and is at its top.
  bool get _canPull =>
      _scroll.hasClients &&
      _scroll.position.maxScrollExtent > 0 &&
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
      // The sheet leaves from where the finger left it.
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
          // On top of everything: the tab bar does not show through.
          dense: true,
          borderRadius: BorderRadius.circular(AppRadius.l),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The handle and the title stay put above what scrolls, so a
                // drag that starts on them pulls the whole sheet down and
                // closes it, as a sheet's grabber does on iOS.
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

/// The platform's scrolling, except that while the sheet is pulled down
/// the content neither moves under the finger nor flies on after it.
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

/// The handle, the title and the optional message at the top of a glass
/// sheet.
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

/// How far the glass sheet floats above the screen's bottom edge, before its
/// own gap: over the keyboard while it is open, otherwise over the iPhone's
/// home indicator or Android's navigation bar. `useSafeArea` keeps a sheet
/// clear of the top and the sides only, and from Android 15 the app draws
/// under the navigation bar, whose buttons would cover the last row.
double glassSheetBottomInset(MediaQueryData media) =>
    math.max(media.viewInsets.bottom, media.viewPadding.bottom);
