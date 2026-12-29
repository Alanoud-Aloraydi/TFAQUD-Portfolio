import 'package:flutter/widgets.dart';

extension ScrollInsets on BuildContext {
  EdgeInsets scrollPadding(EdgeInsets base) {
    final EdgeInsets bars = MediaQuery.paddingOf(this);
    return base.copyWith(
      top: base.top + bars.top,
      bottom: base.bottom + bars.bottom,
    );
  }
}
