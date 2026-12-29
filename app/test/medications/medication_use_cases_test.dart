import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/features/medications/data/models/medication_names.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:app/features/medications/domain/repositories/medications_repository.dart';
import 'package:app/features/medications/domain/usecases/dose_answers.dart';
import 'package:app/features/medications/domain/usecases/earlier_doses.dart';
import 'package:app/features/medications/domain/usecases/medication_plan_changes.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

void main() {
  group('DoseAnswers', () {
    const DoseAnswers answers = DoseAnswers();
    final DateTime now = DateTime.utc(2026, 10, 1, 9);

    test('a dose is taken now unless another time is given', () {
      final DateTime earlier = now.subtract(const Duration(hours: 1));

      expect(answers.taken(null, now)!.takenAt, now);
      expect(answers.taken(earlier, now)!.takenAt, earlier);
    });

    test('a dose cannot be taken in the future', () {
      final DateTime later = now.add(const Duration(minutes: 1));

      expect(answers.taken(later, now), isNull);
    });

    test('an answer goes to its own dose on its own day', () {
      final DoseRecord saved = DoseRecord(
        id: 'record-1',
        outcome: DoseOutcome.taken,
        recordedAt: now,
      );
      final List<DoseOccurrence> doses = <DoseOccurrence>[
        _dose(day: 1),
        _dose(day: 2),
      ];

      final List<DoseOccurrence> after = answers.withSaved(
        doses,
        doses.first,
        saved,
      );

      expect(after.first.record, saved);
      expect(after.last.record, isNull);
    });

    test('only a dose that changed on the server is stale', () {
      expect(answers.isStale(const NotFoundFailure()), isTrue);
      expect(answers.isStale(const NetworkFailure()), isFalse);
      expect(
        answers.refusalKey(const NotFoundFailure()),
        'medications.dose_gone',
      );
      expect(answers.refusalKey(const NetworkFailure()), 'error.network');
    });
  });

  group('EarlierDoses', () {
    const EarlierDoses earlier = EarlierDoses();

    test('the window ends on the day before what is shown', () {
      final DoseWindow window = earlier.before(
        DateTime(2026, 10, 15),
        DateTime(2026),
      )!;

      expect(window.end, DateTime(2026, 10, 14));
      expect(window.start, DateTime(2026, 9, 13));
    });

    test('it stops at the first day with a plan', () {
      final DoseWindow window = earlier.before(
        DateTime(2026, 10, 15),
        DateTime(2026, 10, 10),
      )!;

      expect(window.start, DateTime(2026, 10, 10));
      expect(
        earlier.before(DateTime(2026, 10, 10), DateTime(2026, 10, 10)),
        isNull,
      );
    });
  });

  group('MedicationPlanChanges', () {
    late _Plans repository;
    late MedicationPlanChanges changes;

    setUp(() {
      repository = _Plans();
      changes = MedicationPlanChanges(MedicationsUseCase(repository));
    });

    test('one plan is read when its page asks and all of them otherwise', () {
      return (
        changes.read('circle-1', 'plan-1'),
        changes.read('circle-1', null),
      ).wait.then((results) {
        expect(results.$1.tryGetSuccess()!.single.id, 'plan-1');
        expect(results.$2.tryGetSuccess()!.length, 2);
      });
    });

    test('a plan that cannot be read gives its reason', () async {
      repository.failure = const NetworkFailure();

      final result = await changes.read('circle-1', 'plan-1');

      expect(result.tryGetError(), const NetworkFailure());
    });

    test('an edit starts from the version that waits when there is one', () {
      changes
        ..revise('circle-1', _plan('plan-1'), _draft())
        ..revise('circle-1', _plan('plan-1', pending: 4), _draft());

      expect(repository.expected, <int>[1, 4]);
    });

    test('only a waiting edit can be cancelled', () {
      expect(changes.cancelPending('circle-1', _plan('plan-1')), isNull);

      changes.cancelPending('circle-1', _plan('plan-1', pending: 4));

      expect(repository.expected, <int>[4]);
    });

    test('a changed plan keeps its place', () {
      final MedicationPlan changed = _plan('plan-1', pending: 2);

      expect(
        changes.replace(<MedicationPlan>[
          _plan('plan-1'),
          _plan('plan-2'),
        ], changed),
        <MedicationPlan>[changed, _plan('plan-2')],
      );
    });
  });

  group('the names the server uses', () {
    test('every unit reads back as itself', () {
      for (final DoseUnit unit in DoseUnit.values) {
        expect(doseUnitOf(unit.unitName), unit);
      }
      for (final StrengthUnit unit in StrengthUnit.values) {
        expect(strengthUnitOf(unit.symbol), unit);
      }
    });

    test('a skip reason of a newer server reads as another reason', () {
      expect(doseSkipReasonOf(null), isNull);
      expect(doseSkipReasonOf('new_reason'), DoseSkipReason.other);
    });
  });
}

DoseOccurrence _dose({required int day}) => DoseOccurrence(
  planId: 'plan-1',
  scheduleId: 'schedule-1',
  scheduledOn: DateTime(2026, 10, day),
  time: '08:00',
  name: 'Medicine',
  strengthValue: 5,
  strengthUnit: StrengthUnit.milligram,
  dosageForm: DosageForm.tablet,
  doseValue: 1,
  doseUnit: DoseUnit.tablet,
);

MedicationVersion _version(int number) => MedicationVersion(
  number: number,
  name: 'Medicine',
  strengthValue: 5,
  strengthUnit: StrengthUnit.milligram,
  dosageForm: DosageForm.tablet,
  startsOn: DateTime(2026, 10),
  effectiveFromOn: DateTime(2026, 10),
  schedules: const [],
);

MedicationPlan _plan(String id, {int? pending}) => MedicationPlan(
  id: id,
  createdAt: DateTime.utc(2026, 10),
  version: _version(1),
  pendingVersion: pending == null ? null : _version(pending),
);

MedicationPlanDraft _draft() => MedicationPlanDraft(
  name: 'Medicine',
  strengthValue: 5,
  strengthUnit: StrengthUnit.milligram,
  dosageForm: DosageForm.tablet,
  startsOn: DateTime(2026, 10),
  schedules: const [],
);

class _Plans extends Fake implements MedicationsRepository {
  final List<int> expected = <int>[];
  Failure? failure;

  @override
  Future<Result<List<MedicationPlan>, Failure>> getPlans(
    String circleId,
  ) async => Success(<MedicationPlan>[_plan('plan-1'), _plan('plan-2')]);

  @override
  Future<Result<MedicationPlan, Failure>> getPlan(
    String circleId,
    String planId,
  ) async => failure == null ? Success(_plan(planId)) : Error(failure!);

  @override
  Future<Result<MedicationPlan, Failure>> revisePlan(
    String circleId,
    String planId,
    int expectedVersion,
    MedicationPlanDraft draft,
  ) async {
    expected.add(expectedVersion);
    return Success(_plan(planId));
  }

  @override
  Future<Result<MedicationPlan, Failure>> cancelPendingPlan(
    String circleId,
    String planId,
    int expectedVersion,
  ) async {
    expected.add(expectedVersion);
    return Success(_plan(planId));
  }
}
