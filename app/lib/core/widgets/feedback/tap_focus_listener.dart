import 'package:app/core/widgets/feedback/tap_focus.dart';
import 'package:flutter/widgets.dart';

class TapFocusListener extends StatefulWidget {
  const TapFocusListener({
    super.key,
    required this.onWaiting,
    required this.child,
  });

  final ValueChanged<String> onWaiting;
  final Widget child;

  @override
  State<TapFocusListener> createState() => _TapFocusListenerState();
}

class _TapFocusListenerState extends State<TapFocusListener> {
  @override
  void initState() {
    super.initState();
    TapFocus.instance.addListener(_tell);
    // Not during the build that mounts it
    WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
  }

  @override
  void dispose() {
    TapFocus.instance.removeListener(_tell);
    super.dispose();
  }

  void _tell() {
    final String? waiting = TapFocus.instance.waiting;
    if (mounted && waiting != null) widget.onWaiting(waiting);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
