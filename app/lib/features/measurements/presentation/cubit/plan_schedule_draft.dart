import 'package:app/core/constants/plan_limits.dart';
import 'package:flutter/material.dart';

class PlanScheduleDraft {
  PlanScheduleDraft(this.readings, this.start);

  static const int maxReadings = 6;

  final List<PlanReadingDraft> readings;
  final Set<int> days = {1, 2, 3, 4, 5, 6, 7};

  DateTime start;
  int? missedAfter = PlanLimits.defaultMissedAfterMinutes;
}

class PlanReadingDraft {
  PlanReadingDraft(this.time, this.measurementState);

  TimeOfDay time;
  String? measurementState;

  String get clock =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}
