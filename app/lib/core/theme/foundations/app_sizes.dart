import 'package:flutter/material.dart';

abstract class AppSizes {
  AppSizes._();

  static const double touch = 44;

  static const double glassButton = 44;

  static const double button = 48;

  static const double buttonAnswer = 56;

  static const double field = 52;

  static const double tabBar = 64;

  static const double icon = 24;
  static const double iconSmall = 20;

  static const double avatar = 40;

  static const double avatarPortrait = 48;

  static const double avatarLarge = 56;

  static const double formLabel = 112;

  static const double compactButton = 48;

  static const double loadingPage = 160;
  static const double spinnerStroke = 2.5;
  static const double pickerViewport = 216;
  static const double alertWidth = 320;
  static const double iconAction = 28;
  static const double iconEmpty = 36;
  static const double iconHero = 56;
  static const double divider = 1;
  static const double border = 1;
  static const double borderEmphasis = 2;
}

abstract class AppRadius {
  AppRadius._();

  static const double xl = 36;
  static const double l = 28;
  static const double m = 20;
  static const double s = 12;
  static const double xs = 4;

  static const double capsule = 999;

  static const double card = l;
  static const double field = s;
  static const double sheet = l;

  static RoundedSuperellipseBorder shape(
    double radius, {
    BorderSide side = BorderSide.none,
  }) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      side: side,
    );
  }
}
