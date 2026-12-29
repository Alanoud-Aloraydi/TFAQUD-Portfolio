import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

abstract class AppMotion {
  AppMotion._();

  static const Duration fieldFeedback = Duration(milliseconds: 120);
  static const Duration formScroll = Duration(milliseconds: 200);

  static const Duration segmentSlide = Duration(milliseconds: 260);
  static const Duration contentEnter = Duration(milliseconds: 280);
  static const Duration contentExit = Duration(milliseconds: 160);
  static const Duration alert = Duration(milliseconds: 320);
  static const Duration menuEnter = Duration(milliseconds: 420);
  static const Duration menuExit = Duration(milliseconds: 260);
  static const Duration shimmer = Duration(milliseconds: 1400);

  static const Duration loaderTurn = Duration(milliseconds: 1600);

  static const Duration logoPulse = Duration(milliseconds: 1100);
  static const Duration launchHold = Duration(milliseconds: 2500);
  static const Duration launchFade = Duration(milliseconds: 450);

  static const Duration refreshDone = Duration(milliseconds: 600);

  static const Duration settingsLead = Duration(seconds: 2);

  static const Duration tapHighlight = Duration(milliseconds: 1000);
  static const Duration tapHighlightFade = Duration(milliseconds: 600);

  static const int branchEnterMilliseconds = 260;
  static const int branchExitMilliseconds = 140;
  static const Duration branchEnterDuration = Duration(
    milliseconds: branchEnterMilliseconds,
  );
  static const Duration branchExitDuration = Duration(
    milliseconds: branchExitMilliseconds,
  );
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve easeInCubic = Curves.easeInCubic;
  static const double alertClosingScale = 0.96;
  static const double alertOpeningScale = 1.08;
  static const Curve alertSpring = Cubic(0.2, 0.9, 0.3, 1.04);
  static const Curve menuSpring = _GlassSpring();
  static const Curve branchEnter = Interval(0.3, 1, curve: Curves.easeOut);
}

class _GlassSpring extends Curve {
  const _GlassSpring();

  static final SpringSimulation _spring = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 300, ratio: 0.72),
    0,
    1,
    0,
  );

  static const double _seconds = 0.42;

  @override
  double transformInternal(double t) => _spring.x(t * _seconds);
}

abstract class AppEffects {
  AppEffects._();

  static const Color interactionOverlay = Color(0x14202734);
  static const Color subtleEdge = Color(0x1F202734);
  static const Color shimmerClear = Color(0x00FFFFFF);
  static const Color shimmerHighlight = Color(0xB3FFFFFF);
  static const List<BoxShadow> alertPanelShadow = <BoxShadow>[
    BoxShadow(color: subtleEdge, blurRadius: 24, offset: Offset(0, 8)),
  ];
  static const List<BoxShadow> segmentShadow = <BoxShadow>[
    BoxShadow(color: interactionOverlay, blurRadius: 4, offset: Offset(0, 1)),
  ];
}
