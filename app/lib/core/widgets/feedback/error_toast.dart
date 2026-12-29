import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:flutter/widgets.dart';

class ErrorToast extends StatefulWidget {
  const ErrorToast({super.key, required this.errorKey, required this.child});

  final String? errorKey;

  final Widget child;

  @override
  State<ErrorToast> createState() => _ErrorToastState();
}

class _ErrorToastState extends State<ErrorToast> {
  @override
  void didUpdateWidget(ErrorToast oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String? key = widget.errorKey;
    if (key == null || key == oldWidget.errorKey) return;
    // A toast cannot be shown while the page builds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppToast.show(context, key, kind: ToastKind.error);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
