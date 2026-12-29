import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:flutter/material.dart';

class TfaqudLoader extends StatefulWidget {
  const TfaqudLoader({
    super.key,
    required this.size,
    this.animating = true,
    this.turn = 0,
  });

  final double size;
  final bool animating;

  final double turn;

  static const String logo = 'assets/images/logo.png';

  @override
  State<TfaqudLoader> createState() => _TfaqudLoaderState();
}

class _TfaqudLoaderState extends State<TfaqudLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: AppMotion.loaderTurn,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(TfaqudLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  void _follow() {
    final bool turning =
        widget.animating && !MediaQuery.disableAnimationsOf(context);
    if (turning && !_turn.isAnimating) {
      _turn.repeat();
    } else if (!turning) {
      _turn
        ..stop()
        ..value = widget.animating ? 0 : widget.turn % 1;
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RotationTransition(
      turns: _turn,
      child: Image.asset(
        TfaqudLoader.logo,
        width: widget.size,
        height: widget.size,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}
