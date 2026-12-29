import 'package:easy_localization/easy_localization.dart';

import 'dart:async';

import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/widgets/layout/inset_text.dart';
import 'package:flutter/widgets.dart';

class FieldWithError extends StatefulWidget {
  const FieldWithError({super.key, required this.child, this.error})
    : _draws = true;

  const FieldWithError.reveal({super.key, required this.child, this.error})
    : _draws = false;

  final Widget child;

  final String? error;

  final bool _draws;

  @override
  State<FieldWithError> createState() => _FieldWithErrorState();
}

class _FieldWithErrorState extends State<FieldWithError> {
  @override
  void didUpdateWidget(FieldWithError oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.error == null || widget.error == oldWidget.error) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          duration: AppMotion.formScroll,
          alignment: 0.3,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final String? error = widget.error;
    if (!widget._draws) return widget.child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[widget.child, if (error != null) InsetRowError(error)],
    );
  }
}

// The text of an error under the field it belongs to
String? fieldError(BuildContext context, String? errorKey, String key) =>
    errorKey == key ? context.tr(key) : null;
