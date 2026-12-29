import 'package:app/core/theme/foundations/app_sizes.dart';

abstract class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  static const double space2 = sm;
  static const double space4 = lg;

  static const double space5 = 20;

  static const double space10 = 40;

  static const double inset = lg;
  static const double labelGap = sm;

  static const double tight = 6;
}

abstract final class AppItemCard {
  AppItemCard._();

  static const double padding = AppSpacing.lg;

  static const double gap = AppSpacing.sm;

  static const double listGap = AppSpacing.md;

  static const double timeColumn = 48;

  static const double leading = AppSizes.avatar;

  static const double touch = AppSizes.button;

  static const double stackedTextScale = 1.3;
}
