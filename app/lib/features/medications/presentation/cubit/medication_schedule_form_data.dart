import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:flutter/material.dart';

class ScheduleFormData {
  ScheduleFormData({
    required this.time,
    required double dose,
    required Set<int> weekdays,
    required this.doseUnit,
    String? instructions,
    this.repeat = ScheduleRepeat.weekly,
    this.intervalDays = defaultIntervalDays,
    this.formerMonthDays = const <int>[],
  }) : assert(repeat != ScheduleRepeat.monthly),
       doseController = TextEditingController(text: _number(dose)),
       instructionsController = TextEditingController(text: instructions),
       weekdays = {...weekdays};

  static const int defaultIntervalDays = 2;

  static const int monthlyIntervalDays = 30;

  TimeOfDay time;
  DoseUnit doseUnit;

  ScheduleRepeat repeat;
  final TextEditingController doseController;
  final TextEditingController instructionsController;
  final Set<int> weekdays;

  int intervalDays;

  final List<int> formerMonthDays;

  bool get hasDays => repeat != ScheduleRepeat.weekly || weekdays.isNotEmpty;
  final FocusNode doseFocus = FocusNode();
  final FocusNode weekdaysFocus = FocusNode();

  void dispose() {
    doseController.dispose();
    instructionsController.dispose();
    doseFocus.dispose();
    weekdaysFocus.dispose();
  }

  static String _number(double value) =>
      value.toString().replaceFirst(RegExp(r'\.0$'), '');
}

String formTimeText(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

String formNumberText(double value) =>
    value.toString().replaceFirst(RegExp(r'\.0$'), '');

String? optionalText(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

bool isDecimalText(String value) =>
    RegExp(r'^(?:0|[1-9][0-9]*)(?:\.[0-9]+)?$').hasMatch(value);

enum MedicationFormField { name, strength, period, dose, weekdays, missedAfter }
