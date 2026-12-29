import 'package:app/features/prayer_times/data/models/prayer_day_model.dart';
import 'package:app/features/prayer_times/data/datasources/prayer_times_remote_data_source.dart';
import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:app/features/circles/data/repositories/emergency_card_pdf_exporter.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/circles/domain/usecases/share_emergency_card.dart';
import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/features/weather/domain/repositories/weather_source.dart';
import 'package:app/features/onboarding/di/onboarding_dependencies.dart';
import 'package:app/features/weather/domain/usecases/read_weather.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:app/app/widgets/app_dependencies.dart';
import 'package:app/features/weather/domain/entities/patient_weather.dart';
import 'package:app/features/reminders/data/repositories/snooze_store_impl.dart';
import 'package:app/core/network/repository_guard.dart';

import 'auth_fakes.dart';

import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/storage/shared_preferences_store.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/core/widgets/overlays/app_alert.dart';
import 'package:app/core/widgets/overlays/glass_menu.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/home/di/home_dependencies.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/home/presentation/widgets/home_shell_view.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/measurements/domain/entities/measurement_plan.dart';
import 'package:app/features/measurements/domain/entities/measurement_reading.dart';
import 'package:app/features/measurements/domain/repositories/measurements_repository.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/repositories/medications_repository.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/prayer_times/data/repositories/prayer_times_repository_impl.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:app/features/push/domain/usecases/push_registration.dart';
import 'package:app/features/reminders/data/localized_reminder_texts.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/shell/presentation/widgets/app_shell.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'circles_fakes.dart';
import 'home_fakes.dart';
import 'phone_fakes.dart';
import 'widget_harness.dart';

class SignedInTokens implements TokenStorage {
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
  Future<String?> readAccessToken() async => 'test-access-token';

  @override
  Future<String?> readRefreshToken() async => 'test-refresh-token';

  @override
  Future<void> clear({int? expectedRevision}) async {}
}

class EmptyMedicationsRepository extends Fake implements MedicationsRepository {
  @override
  Future<Result<List<MedicationPlan>, Failure>> getPlans(
    String circleId,
  ) async => const Success([]);

  @override
  Future<Result<List<DoseOccurrence>, Failure>> getOccurrences(
    String circleId,
    DateTime from,
    DateTime to, {
    String? planId,
  }) async => const Success([]);
}

class EmptyMeasurementsRepository extends Fake
    with RepositoryGuard
    implements MeasurementsRepository {
  @override
  Stream<String> get changes => const Stream.empty();

  @override
  Stream<String> get recorded => const Stream.empty();

  @override
  Future<Result<List<MeasurementReading>, Failure>> allReadings(
    String circleId,
  ) => guard(() async => const []);

  @override
  Future<Result<DateTime?, Failure>> firstReadingOn(String circleId) =>
      guard(() async => null);

  @override
  Future<Result<List<MeasurementPlan>, Failure>> plans(String circleId) =>
      guard(() async => const []);

  @override
  Future<Result<List<MeasurementOccurrence>, Failure>> occurrences(
    String circleId,
    DateTime from,
    DateTime to,
  ) => guard(() async => const []);

  @override
  Future<Result<List<MeasurementReading>, Failure>> readings(
    String circleId,
    DateTime from,
    DateTime to,
  ) => guard(() async => const []);
}

class EmptyAppointmentsRepository extends Fake
    with RepositoryGuard
    implements AppointmentsRepository {
  @override
  Stream<String> get changes => const Stream.empty();

  @override
  Future<Result<List<CareAppointment>, Failure>> appointments(
    String circleId,
  ) => guard(() async => const []);
}

class OfflinePrayerTimes extends Fake implements PrayerTimesRemoteDataSource {
  int reads = 0;
  bool cityListed = true;

  @override
  Future<PrayerDayModel> getToday(String circleId) async {
    reads++;
    if (!cityListed) throw _cityUnknown();
    final today = DateUtils.dateOnly(
      DateTime.now().toUtc().add(const Duration(hours: 3)),
    );
    return PrayerDayModel(
      PrayerDay(
        date: today,
        city: 'الرياض',
        times: const {
          Prayer.fajr: '05:00',
          Prayer.dhuhr: '12:00',
          Prayer.asr: '15:00',
          Prayer.maghrib: '18:00',
          Prayer.isha: '19:30',
        },
      ),
    );
  }
}

DioException _cityUnknown() {
  final RequestOptions request = RequestOptions(path: '/');
  return DioException.badResponse(
    statusCode: 404,
    requestOptions: request,
    response: Response<Object?>(
      requestOptions: request,
      statusCode: 404,
      data: const <String, Object?>{
        'error': <String, Object?>{'code': 'prayer_city_unknown'},
      },
    ),
  );
}

class _NoWeather implements WeatherSource {
  const _NoWeather();

  @override
  Future<PatientWeather?> now(double latitude, double longitude) async => null;
}

Future<void> pumpApp(WidgetTester tester) async {
  AppRouter.router.go(Routes.today);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar')],
      path: 'assets/translations',
      startLocale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      saveLocale: false,
      assetLoader: const TestTranslations(),
      child: Builder(
        builder: (BuildContext context) => MaterialApp.router(
          routerConfig: AppRouter.router,
          builder: (context, child) => AppDependencies(
            child: ValueListenableBuilder(
              valueListenable: GetIt.I<ShownCircleClock>(),
              builder: (context, clock, _) =>
                  PatientClockScope(clock: clock, child: child!),
            ),
          ),
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: AppTheme.lightTheme,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder findAlert() => find.byWidgetPredicate((Widget w) => w is AppAlert);

Finder inBar(String text) =>
    find.descendant(of: find.byType(AppBottomBar), matching: find.text(text));

Future<void> tapInSheet(WidgetTester tester, String text) async {
  await tester.tap(
    find.descendant(of: find.byType(GlassMenu), matching: find.text(text)),
  );
  await tester.pumpAndSettle();
}

Future<void> chooseCircle(WidgetTester tester, String name) async {
  await tester.tap(find.byType(HomeWidget));
  await tester.pumpAndSettle();
  await tapInSheet(tester, name);
}

Future<void> openAddCircle(WidgetTester tester) async {
  await tester.tap(find.byType(HomeWidget));
  await tester.pumpAndSettle();
  await tapInSheet(tester, 'topbar.add_circle'.tr());
}

void tallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

final home = HomeFakeRepository();
final circles = CirclesFakeRepository();
final auth = OfflineAuthRepository();
final onboarding = OfflineProfileRepository();
final photoRepository = OfflinePhotoRepository();
final phone = FakePhoneNotifications();
final remotePush = FakeRemotePush();
late OfflinePrayerTimes prayerTimes;

void setUpShellApp() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AppCalendar.choice.value = DateCalendar.gregorian;
    await EasyLocalization.ensureInitialized();
  });

  setUp(() {
    prayerTimes = OfflinePrayerTimes();
    GetIt.I.registerSingleton<TokenStorage>(SignedInTokens());
    GetIt.I.registerSingleton<AuthUseCase>(AuthUseCase(auth));
    GetIt.I.registerSingleton<MyCirclesUseCase>(MyCirclesUseCase(home));
    GetIt.I.registerSingleton<ProfileUseCase>(ProfileUseCase(onboarding));
    GetIt.I.registerSingleton<CirclesUseCase>(CirclesUseCase(circles));
    GetIt.I.registerSingleton<CircleRequestsUseCase>(
      CircleRequestsUseCase(circles),
    );
    GetIt.I.registerSingleton<MedicalFileUseCase>(MedicalFileUseCase(circles));
    GetIt.I.registerSingleton<ShareEmergencyCard>(
      const ShareEmergencyCard(EmergencyCardPdfExporter()),
    );
    GetIt.I.registerSingleton<MedicationsUseCase>(
      MedicationsUseCase(EmptyMedicationsRepository()),
    );
    GetIt.I.registerSingleton<MeasurementsUseCase>(
      MeasurementsUseCase(EmptyMeasurementsRepository()),
    );
    GetIt.I.registerSingleton<AppointmentsUseCase>(
      AppointmentsUseCase(EmptyAppointmentsRepository()),
    );
    GetIt.I.registerSingleton<PhoneNotifications>(phone);
    GetIt.I.registerSingleton<DoseReminders>(
      DoseReminders(
        GetIt.I<MedicationsUseCase>(),
        phone,
        texts: const LocalizedReminderTexts(),
        store: const SharedPreferencesStore(),
        snoozeStore: const SnoozeStoreImpl(SharedPreferencesStore()),
        measurements: GetIt.I<MeasurementsUseCase>(),
        appointments: GetIt.I<AppointmentsUseCase>(),
      ),
    );
    GetIt.I.registerSingleton<CalendarSync>(FakeCalendarSync());
    GetIt.I.registerSingleton<CalendarChoices>(
      CalendarChoices(GetIt.I<CalendarSync>()),
    );
    GetIt.I.registerSingleton<RemotePush>(remotePush);
    GetIt.I.registerSingleton<PushRegistration>(
      PushRegistration(phone, remote: remotePush),
    );
    GetIt.I.registerSingleton<PrayerTimesUseCase>(
      PrayerTimesUseCase(PrayerTimesRepositoryImpl(prayerTimes)),
    );
    GetIt.I.registerSingleton<PhotoRepository>(photoRepository);
    GetIt.I.registerSingleton<ShownCircleClock>(ShownCircleClock());
    GetIt.I.registerSingleton<TaskSnoozer>(GetIt.I<DoseReminders>());
    GetIt.I.registerSingleton<LoadAccount>(
      LoadAccount(
        GetIt.I<CirclesUseCase>(),
        GetIt.I<CircleRequestsUseCase>(),
        GetIt.I<MyCirclesUseCase>(),
      ),
    );
    GetIt.I.registerSingleton<SaveAccountProfile>(
      SaveAccountProfile(
        GetIt.I<ProfileUseCase>(),
        GetIt.I<MyCirclesUseCase>(),
      ),
    );
    GetIt.I.registerSingleton<DeleteAccount>(
      DeleteAccount(GetIt.I<CirclesUseCase>(), GetIt.I<AuthUseCase>()),
    );
    GetIt.I.registerFactory<SignedInPhone>(
      () => SignedInPhone(
        GetIt.I<MyCirclesUseCase>(),
        GetIt.I<DoseReminders>(),
        GetIt.I<CalendarSync>(),
        GetIt.I<PushRegistration>(),
        GetIt.I<PhotoRepository>(),
      ),
    );
    GetIt.I.registerSingleton<ReadWeather>(const ReadWeather(_NoWeather()));
    registerHomeDependencies(GetIt.I);
    registerOnboardingDependencies(GetIt.I);

    home.response = Success(homeData());
    home.selections.clear();
    circles.reset();
    auth.signOuts = 0;
    onboarding.saved.clear();
    onboarding.result = const Success(null);
  });

  tearDown(() => GetIt.I.reset());
}
