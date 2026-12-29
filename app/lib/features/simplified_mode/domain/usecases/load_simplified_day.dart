import 'package:multiple_result/multiple_result.dart';
import 'package:app/core/utils/schedule_day.dart';
import 'package:app/core/errors/data_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';

CareCircleSummary? simplifiedPatientCircle(MyCircles account) =>
    account.circles.where((item) => item.isPatient).firstOrNull;

List<CircleMember> simplifiedFamily(CircleOverview? overview) => <CircleMember>[
  for (final CircleMember member in overview?.members ?? const <CircleMember>[])
    if (!member.isPatient && !member.isYou && member.phoneNumber != null)
      member,
];

Map<String, String> simplifiedReasons(List<MedicationPlan>? plans) =>
    <String, String>{
      for (final MedicationPlan plan in plans ?? const <MedicationPlan>[])
        if (plan.version.reason case final String reason
            when reason.trim().isNotEmpty)
          plan.id: reason.trim(),
    };

class LoadSimplifiedDay {
  LoadSimplifiedDay(
    this._myCircles,
    this._medications,
    this._measurements,
    this._appointments,
    this._circles,
    this._prayers,
  );

  final MyCirclesUseCase _myCircles;
  final MedicationsUseCase _medications;
  final MeasurementsUseCase _measurements;
  final AppointmentsUseCase _appointments;
  final CirclesUseCase _circles;
  final PrayerTimesUseCase _prayers;

  Future<Result<SimplifiedDay, Failure>> call(DateTime now) async {
    final Result<MyCircles, Failure> mine = await _myCircles.getMyCircles();
    final MyCircles? account = mine.tryGetSuccess();
    if (account == null) return Error(mine.tryGetError()!);
    final CareCircleSummary? circle = simplifiedPatientCircle(account);
    if (circle == null) return const Error(EmptyDataFailure());

    final DateTime today = circle.clock.today(now);
    final DateTime tomorrow = addDays(today, 1);
    final (doses, measurements, appointments) = await (
      _medications.getOccurrences(circle.id, today, tomorrow),
      _measurements.occurrences(circle.id, today, today),
      _appointments.appointments(circle.id),
    ).wait;
    final Failure? failure =
        doses.tryGetError() ??
        measurements.tryGetError() ??
        appointments.tryGetError();
    if (failure != null) return Error(failure);

    final (overview, plans, prayers) = await (
      _circles.getCircleOverview(circle.id),
      _medications.getPlans(circle.id),
      _prayers.getToday(circle.id),
    ).wait;

    return Success(
      SimplifiedDay(
        circleId: circle.id,
        circleName: circle.name,
        accountId: account.accountId,
        isPatient: circle.isPatient,
        displayName: account.displayName,
        avatarCode: account.avatarCode,
        timeZone: circle.timeZone,
        doses: doses.tryGetSuccess()!,
        measurements: measurements.tryGetSuccess()!,
        appointments: appointments.tryGetSuccess()!,
        family: simplifiedFamily(overview.tryGetSuccess()),
        reasons: simplifiedReasons(plans.tryGetSuccess()),
        prayers: prayers.tryGetSuccess(),
        latitude: account.latitude,
        longitude: account.longitude,
      ),
    );
  }
}
