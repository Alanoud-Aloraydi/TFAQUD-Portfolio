import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:flutter/widgets.dart';

class PatientClockScope extends InheritedWidget {
  const PatientClockScope({
    super.key,
    required this.clock,
    required super.child,
  });

  final PatientClock clock;

  static PatientClock of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PatientClockScope>()?.clock ??
      PatientClock(defaultPatientZone);

  @override
  bool updateShouldNotify(PatientClockScope oldWidget) =>
      clock != oldWidget.clock;
}
