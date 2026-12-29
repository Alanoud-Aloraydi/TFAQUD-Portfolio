import 'package:flutter/widgets.dart';

class TapToFocus extends StatefulWidget {
  const TapToFocus({super.key, this.focusNode, required this.builder});

  final FocusNode? focusNode;
  final Widget Function(FocusNode node) builder;

  @override
  State<TapToFocus> createState() => _TapToFocusState();
}

class _TapToFocusState extends State<TapToFocus> {
  FocusNode? _own;

  FocusNode get _node => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _node.requestFocus,
    excludeFromSemantics: true,
    child: widget.builder(_node),
  );
}
