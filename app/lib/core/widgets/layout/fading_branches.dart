import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:flutter/material.dart';

class FadingBranches extends StatelessWidget {
  const FadingBranches({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        for (int i = 0; i < children.length; i++)
          FadingBranch(
            active: i == currentIndex,
            still: still,
            child: children[i],
          ),
      ],
    );
  }
}

class FadingBranch extends StatefulWidget {
  const FadingBranch({
    super.key,
    required this.active,
    required this.still,
    required this.child,
  });

  final bool active;
  final bool still;
  final Widget child;

  @override
  State<FadingBranch> createState() => _FadingBranchState();
}

class _FadingBranchState extends State<FadingBranch> {
  late bool _shown = widget.active;

  @override
  void didUpdateWidget(FadingBranch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active) {
      _shown = true;
    } else if (widget.still) {
      _shown = false;
    }
  }

  void _faded() {
    if (!widget.active && mounted) setState(() => _shown = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool active = widget.active;
    return Offstage(
      offstage: !_shown,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeFocus(
          excluding: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: widget.still
                  ? Duration.zero
                  : Duration(
                      milliseconds: active
                          ? AppMotion.branchEnterMilliseconds
                          : AppMotion.branchExitMilliseconds,
                    ),
              curve: active ? AppMotion.branchEnter : AppMotion.easeIn,
              onEnd: widget.still ? null : _faded,
              // A hidden tab pauses its own animations but the fade still runs
              child: TickerMode(enabled: active, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
