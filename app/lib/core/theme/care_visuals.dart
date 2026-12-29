import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

abstract final class CareVisuals {
  static const IconData medicationIcon = CareIcons.pill;
  static const IconData measurementIcon = CareIcons.heartbeat;

  static const Color medicationTile = AppSettingsTileColors.doses;
  static const Color measurementTile = AppSettingsTileColors.measurements;
  static const Color appointmentTile = AppSettingsTileColors.appointments;
}
