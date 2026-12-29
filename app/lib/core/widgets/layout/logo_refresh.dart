import 'package:app/core/widgets/layout/pull_to_refresh.dart';
import 'package:app/core/widgets/layout/refresh_scope.dart';
import 'package:flutter/widgets.dart';

class LogoRefresh extends StatelessWidget {
  const LogoRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => RefreshScope(
    onRefresh: onRefresh,
    child: PullToRefresh(child: child),
  );
}
