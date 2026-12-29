import 'package:app/core/utils/latest_moment.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan_draft.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading_draft.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:app/features/measurements/domain/entities/measurement_conditions.dart';
import 'package:flutter/material.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';

/// The message for numbers that cannot be a reading of this kind
String invalidReadingKey(MeasurementKind kind) =>
    kind == MeasurementKind.glucose
    ? 'measurements.invalid_glucose'
    : 'measurements.invalid_pressure';

/// What the reading sheet holds and the rules it is checked by
class ReadingFormData extends ChangeNotifier {
  ReadingFormData({this.kind = MeasurementKind.bp, String? measurementState})
    : conditions = <String>[?measurementState];

  static const int otherConditionLength = 60;
  static const Set<String> _mealStates = <String>{
    'fasting',
    'before_meal',
    'after_meal',
    'bedtime',
  };

  MeasurementKind kind;
  List<String> conditions;
  TimeOfDay? _picked;
  final TextEditingController systolic = TextEditingController();
  final TextEditingController diastolic = TextEditingController();
  final TextEditingController glucose = TextEditingController();
  final TextEditingController note = TextEditingController();
  final TextEditingController otherCondition = TextEditingController();
  String? errorKey;

  // Shown beside the number and the other errors under the form
  String? get outOfRangeKey =>
      errorKey == invalidReadingKey(kind) ? errorKey : null;

  String? get mealState => conditions.where(_mealStates.contains).firstOrNull;

  int? get _first => int.tryParse(_isPressure ? systolic.text : glucose.text);

  int? get _second => _isPressure ? int.tryParse(diastolic.text) : null;

  bool get _isPressure => kind == MeasurementKind.bp;

  TimeOfDay timeAt(PatientClock clock) =>
      _picked ?? TimeOfDay.fromDateTime(clock.now());

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void refuse(String key) => update(() => errorKey = key);

  void clearError() => update(() => errorKey = null);

  void changeConditions(List<String> value) => update(() => conditions = value);

  void pickTime(TimeOfDay value) => update(() => _picked = value);

  void changeKind(MeasurementKind value) => update(() {
    // That message was about the other kind
    if (outOfRangeKey != null) errorKey = null;
    kind = value;
    final List<String> offered = MeasurementConditions.offered(value).toList();
    conditions = <String>[
      for (final String code in conditions)
        if (offered.contains(code)) code,
    ];
  });

  // Null until the number is whole
  MeasurementLevel? levelIn(NormalRange range) {
    final int? one = _first;
    if (one == null || one < 1) return null;
    if (!_isPressure) return range.levelOf(one);
    final int? two = _second;
    return two == null || two < 1 ? null : range.levelOf(one, two);
  }

  // Null when the number cannot be a reading
  MeasurementReadingDraft? draft(PatientClock clock) {
    final int? one = _first;
    if (one == null || !MeasurementLimits.reading(kind, one, _second)) {
      refuse(invalidReadingKey(kind));
      return null;
    }
    clearError();
    final TimeOfDay time = timeAt(clock);
    return MeasurementReadingDraft(
      kind: kind,
      outcome: MeasurementOutcome.read,
      // The time read is the wall clock of the patient
      measuredAt: latestReadingMoment(clock, '${time.hour}:${time.minute}'),
      valueOne: one,
      valueTwo: _second,
      conditions: conditions,
      otherCondition: conditions.contains('other')
          ? _typed(otherCondition)
          : null,
      note: _typed(note),
    );
  }

  static String? _typed(TextEditingController field) {
    final String text = field.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  void dispose() {
    systolic.dispose();
    diastolic.dispose();
    glucose.dispose();
    note.dispose();
    otherCondition.dispose();
    super.dispose();
  }
}
