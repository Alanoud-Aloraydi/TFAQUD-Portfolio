import 'package:app/core/utils/patient_clock.dart';
import 'package:app/features/measurements/data/models/measurement_names.dart';
import 'package:app/features/measurements/domain/entities/measurement.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plan_form_data.dart';
import 'package:app/features/measurements/presentation/cubit/plan_schedule_draft.dart';
import 'package:app/features/measurements/presentation/cubit/reading_form_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MeasurementPlanFormData', () {
    late MeasurementPlanFormData form;
    final DateTime today = DateTime(2026, 10, 15);

    setUp(() {
      form = MeasurementPlanFormData(today);
      addTearDown(form.dispose);
    });

    test('a new form is ready and starts today', () {
      expect(form.isReady(), isTrue);
      expect(form.draft.startsOn, today);
      expect(form.draft.times.single.time, '07:30');
    });

    test('a plan needs a day and an answer takes the error away', () {
      form.schedule.days.clear();

      expect(form.isReady(), isFalse);
      expect(form.errorKey, 'measurements.days_required');

      form.answer(() => form.schedule.days.add(1));
      expect(form.errorKey, isNull);
      expect(form.isReady(), isTrue);
    });

    test('two readings cannot share a time', () {
      form.schedule.readings.add(
        PlanReadingDraft(const TimeOfDay(hour: 7, minute: 30), 'after_meal'),
      );

      expect(form.isReady(), isFalse);
      expect(form.errorKey, 'measurements.times_repeat');
    });

    test('a new reading comes three hours later within the same day', () {
      form.addReading();
      expect(form.schedule.readings.last.clock, '10:30');

      form.schedule.readings.last.time = const TimeOfDay(hour: 22, minute: 0);
      form.addReading();
      expect(form.schedule.readings.last.clock, '23:00');
    });

    test('the times are sent in their order', () {
      form.addReading();
      form.schedule.readings.last.time = const TimeOfDay(hour: 6, minute: 0);

      expect(form.draft.times.map((item) => item.time), <String>[
        '06:00',
        '07:30',
      ]);
    });

    test('an error without a field here is left to the page', () {
      expect(form.refuse('error.network'), isFalse);
      expect(form.errorKey, isNull);
    });

    test('a plan is filled once and never starts in the past', () {
      MeasurementPlan plan(String time) => MeasurementPlan(
        id: 'plan-1',
        kind: MeasurementKind.bp,
        history: const [],
        version: MeasurementVersion(
          id: 'version-1',
          number: 1,
          effectiveFromOn: DateTime(2026, 9),
          time: time,
          weekdays: const <int>[1, 3],
          missedAfterMinutes: 60,
        ),
      );

      form
        ..fill(plan('09:15'))
        ..fill(plan('11:00'));

      expect(form.kind, MeasurementKind.bp);
      expect(form.draft.times.single.time, '09:15');
      expect(form.draft.weekdays, <int>[1, 3]);
      expect(form.draft.startsOn, today);
    });
  });

  group('ReadingFormData', () {
    final PatientClock clock = PatientClock(
      'Asia/Riyadh',
      clock: () => DateTime.utc(2026, 10, 15, 9),
    );
    late ReadingFormData form;

    setUp(() {
      form = ReadingFormData();
      addTearDown(form.dispose);
    });

    test('a pressure needs both of its numbers', () {
      form.systolic.text = '120';
      expect(form.draft(clock), isNull);
      expect(form.outOfRangeKey, 'measurements.invalid_pressure');

      form.diastolic.text = '80';
      final MeasurementReadingDraft draft = form.draft(clock)!;
      expect((draft.valueOne, draft.valueTwo), (120, 80));
      expect(form.errorKey, isNull);
    });

    test('the message is about the kind typed and leaves with it', () {
      form.changeKind(MeasurementKind.glucose);
      form.glucose.text = '900';
      expect(form.draft(clock), isNull);
      expect(form.outOfRangeKey, 'measurements.invalid_glucose');

      form.changeKind(MeasurementKind.bp);
      expect(form.errorKey, isNull);
    });

    test('a time still ahead today means yesterday', () {
      form
        ..systolic.text = '120'
        ..diastolic.text = '80'
        ..pickTime(const TimeOfDay(hour: 23, minute: 0));

      expect(form.draft(clock)!.measuredAt, DateTime.utc(2026, 10, 14, 20));
    });

    test('a condition of one kind does not stay with the other', () {
      form
        ..changeKind(MeasurementKind.glucose)
        ..changeConditions(<String>['fasting']);
      expect(form.mealState, 'fasting');

      form.changeKind(MeasurementKind.bp);
      expect(form.conditions, isEmpty);
    });

    test('empty words are not sent', () {
      form
        ..systolic.text = '120'
        ..diastolic.text = '80'
        ..note.text = '  ';

      expect(form.draft(clock)!.note, isNull);
    });
  });

  group('the names the server uses', () {
    test('every kind and state reads back as itself', () {
      for (final MeasurementKind kind in MeasurementKind.values) {
        expect(measurementKindOf(kind.kindName), kind);
      }
    });

    test('an item this version does not know is left out', () {
      final List<MeasurementKind> kinds = knownMeasurementItems(
        <Map<String, dynamic>>[
          <String, dynamic>{'kind': 'glucose'},
          <String, dynamic>{'kind': 'weight'},
        ],
        (Map<String, dynamic> json) => measurementKindOf(json['kind']),
      );

      expect(kinds, <MeasurementKind>[MeasurementKind.glucose]);
    });
  });
}
