import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:flutter/foundation.dart';

class ShownCircleClock extends ValueNotifier<PatientClock> {
  ShownCircleClock() : super(PatientClock(defaultPatientZone));

  void show(String zone) {
    if (value.zone != zone) value = PatientClock(zone);
  }
}
