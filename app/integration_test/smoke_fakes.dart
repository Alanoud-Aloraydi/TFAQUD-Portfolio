import 'package:app/features/account/domain/entities/profile_changes.dart';
import 'package:app/features/prayer_times/data/models/prayer_day_model.dart';
import 'package:app/features/prayer_times/data/datasources/prayer_times_remote_data_source.dart';
import 'package:app/core/network/repository_guard.dart';

import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/entities/reminder_circle.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:app/features/account/domain/repositories/profile_repository.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:app/features/auth/domain/entities/code_request.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/domain/repositories/auth_repository.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/repositories/measurements_repository.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/repositories/medications_repository.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class SmokeSignedInTokens implements TokenStorage {
  @override
  int get revision => 0;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}

  @override
  Future<void> renewTokens(
    String accessToken, {
    String? refreshToken,
    int? expectedRevision,
  }) async {}

  @override
  Future<String?> readAccessToken() async => 'smoke-access-token';

  @override
  Future<String?> readRefreshToken() async => 'smoke-refresh-token';

  @override
  Future<void> clear({int? expectedRevision}) async {}
}

class SmokeAuthRepository implements AuthRepository {
  @override
  Future<Result<CodeRequest, Failure>> requestCode(
    String login, {
    String? verificationId,
  }) async => const Success(
    CodeRequest(verificationId: 'verification-id', resendAfterSeconds: 30),
  );

  @override
  Future<Result<SignInResult, Failure>> verifyCode({
    required String verificationId,
    required String code,
  }) async => const Success(SignInResult(needsProfile: false));

  @override
  Set<IdentityProvider> get providers => const <IdentityProvider>{};

  @override
  Future<Result<SignInResult?, Failure>> signInWith(
    IdentityProvider provider,
  ) async => const Success(null);

  @override
  Future<Result<SignInResult, Failure>> confirmEmail({
    required String verificationId,
    required String code,
  }) async => const Success(SignInResult(needsProfile: false));

  @override
  Future<Result<SignInResult, Failure>> agreeToPolicy() async =>
      const Success(SignInResult(needsProfile: false));

  @override
  Future<Result<bool, Failure>> signOut() async => const Success(true);

  @override
  Future<Result<SignInResult?, Failure>> restoreSession() async =>
      const Success(SignInResult(needsProfile: false));
}

class SmokeProfileRepository implements ProfileRepository {
  @override
  Future<Result<void, Failure>> saveProfile(ProfileChanges changes) async =>
      const Success(null);
}

class SmokeMedicationsRepository extends Fake implements MedicationsRepository {
  @override
  Future<Result<List<MedicationPlan>, Failure>> getPlans(
    String circleId,
  ) async => const Success(<MedicationPlan>[]);

  @override
  Future<Result<List<DoseOccurrence>, Failure>> getOccurrences(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) async => const Success(<DoseOccurrence>[]);
}

class SmokeMeasurementsRepository extends Fake
    with RepositoryGuard
    implements MeasurementsRepository {
  @override
  Stream<String> get changes => const Stream<String>.empty();

  @override
  Stream<String> get recorded => const Stream<String>.empty();

  @override
  Future<Result<List<MeasurementReading>, Failure>> allReadings(
    String circleId,
  ) => guard(() async => const <MeasurementReading>[]);

  @override
  Future<Result<DateTime?, Failure>> firstReadingOn(String circleId) =>
      guard(() async => null);

  @override
  Future<Result<List<MeasurementPlan>, Failure>> plans(String circleId) =>
      guard(() async => const <MeasurementPlan>[]);

  @override
  Future<Result<List<MeasurementOccurrence>, Failure>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  ) => guard(() async => const <MeasurementOccurrence>[]);

  @override
  Future<Result<List<MeasurementReading>, Failure>> readings(
    String circleId,
    DateTime from,
    DateTime to,
  ) => guard(() async => const <MeasurementReading>[]);
}

class SmokeAppointmentsRepository extends Fake
    with RepositoryGuard
    implements AppointmentsRepository {
  @override
  Stream<String> get changes => const Stream<String>.empty();

  @override
  Future<Result<List<CareAppointment>, Failure>> appointments(
    String circleId,
  ) => guard(() async => const <CareAppointment>[]);
}

class SmokeCalendarSync extends Fake implements CalendarSync {
  @override
  Future<bool> isEnabled(
    String circleId,
    CalendarSyncCategory category,
  ) async => false;

  @override
  Future<void> setEnabled(
    String circleId,
    CalendarSyncCategory category,
    bool value,
  ) async {}

  @override
  Future<void> sync(List<ReminderCircle> circles) async {}

  @override
  Future<void> refresh() async {}

  @override
  Future<void> clear() async {}
}

class SmokePrayerTimes extends Fake implements PrayerTimesRemoteDataSource {
  @override
  Future<PrayerDayModel> getToday(String circleId) async => PrayerDayModel(
    PrayerDay(
      date: DateUtils.dateOnly(DateTime.now()),
      city: 'الرياض',
      times: const <Prayer, String>{
        Prayer.fajr: '05:00',
        Prayer.dhuhr: '12:00',
        Prayer.asr: '15:00',
        Prayer.maghrib: '18:00',
        Prayer.isha: '19:30',
      },
    ),
  );
}
