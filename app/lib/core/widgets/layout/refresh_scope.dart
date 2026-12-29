import 'package:flutter/widgets.dart';

class RefreshScope extends StatefulWidget {
  const RefreshScope({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  static Future<void> Function()? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PullScope>()?.pull;

  static Listenable? pullsOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PullScope>()?.pulls;

  static Listenable withPulls(BuildContext context, Listenable changes) =>
      Listenable.merge(<Listenable?>[changes, pullsOf(context)]);

  @override
  State<RefreshScope> createState() => _RefreshScopeState();
}

class _RefreshScopeState extends State<RefreshScope> {
  final ValueNotifier<int> _pulls = ValueNotifier<int>(0);

  Future<void> _pull() {
    _pulls.value++;
    return widget.onRefresh();
  }

  @override
  void dispose() {
    _pulls.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _PullScope(pull: _pull, pulls: _pulls, child: widget.child);
}

class _PullScope extends InheritedWidget {
  const _PullScope({
    required this.pull,
    required this.pulls,
    required super.child,
  });

  final Future<void> Function() pull;
  final Listenable pulls;

  @override
  bool updateShouldNotify(_PullScope oldWidget) => false;
}

enum RefreshStage {
  idle(null),
  pulling('refresh.pull'),
  armed('refresh.release'),
  loading('refresh.loading'),
  done('refresh.done');

  const RefreshStage(this.wordsKey);

  final String? wordsKey;

  bool get isHeld => this == loading || this == done;
}
