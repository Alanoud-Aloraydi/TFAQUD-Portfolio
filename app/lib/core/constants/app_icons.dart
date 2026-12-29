import 'package:app/core/constants/icons/phosphor_font.dart';
import 'package:flutter/widgets.dart';

export 'package:app/core/constants/icons/action_icons.dart';

abstract final class ScheduleIcons {
  static const IconData calendar = IconData(
    0xe10a,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData calendarPlus = IconData(
    0xe714,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData clock = IconData(
    0xe19a,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData timer = IconData(
    0xe492,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData mapPin = IconData(
    0xe316,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );
}

abstract final class ArrowIcons {
  static const IconData back = IconData(
    0xe058,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
    matchTextDirection: true,
  );

  static const IconData forward = IconData(
    0xe13a,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
    matchTextDirection: true,
  );

  static const IconData next = IconData(
    0xe06c,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
    matchTextDirection: true,
  );

  static const IconData caretDown = IconData(
    0xe136,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData caretUp = IconData(
    0xe13c,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData caretUpDown = IconData(
    0xe140,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );
}

abstract final class NoticeIcons {
  static const IconData info = IconData(
    0xe2ce,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData warning = IconData(
    0xe4e0,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData warningCircle = IconData(
    0xe4e2,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData bell = IconData(
    0xe0ce,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData lock = IconData(
    0xe308,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData export = IconData(
    0xeaf0,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData share = IconData(
    0xe408,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );
}

abstract final class TabIcons {
  // iOS draws tab bar symbols filled so the native bar has its own tab_* images

  static const IconData tabToday = IconData(
    0xe2c2,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData tabTodayFill = IconData(
    0xe2c2,
    fontFamily: phosphorFillFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData tabPlan = IconData(
    0xe570,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData tabPlanFill = IconData(
    0xe570,
    fontFamily: phosphorFillFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData tabRecord = IconData(
    0xe34e,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData tabRecordFill = IconData(
    0xe34e,
    fontFamily: phosphorFillFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData tabCircleFill = IconData(
    0xe4d6,
    fontFamily: phosphorFillFamily,
    fontPackage: phosphorPackage,
  );
}

abstract final class CareIcons {
  static const IconData pill = IconData(
    0xe700,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData drop = IconData(
    0xe210,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData heartbeat = IconData(
    0xe2ac,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData heart = IconData(
    0xe2a8,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData firstAid = IconData(
    0xe56e,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData fileText = IconData(
    0xe23a,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData listPlus = IconData(
    0xe2f8,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );

  static const IconData siren = IconData(
    0xe9b8,
    fontFamily: phosphorFamily,
    fontPackage: phosphorPackage,
  );
}
