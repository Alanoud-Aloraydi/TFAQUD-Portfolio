import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/features/onboarding/di/onboarding_dependencies.dart';
import 'package:app/features/home/di/home_dependencies.dart';
import 'package:app/features/weather/di/weather_dependencies.dart';
import 'package:app/features/account/domain/usecases/signed_in_phone.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:app/app/widgets/app_dependencies.dart';
import 'package:app/features/reminders/data/repositories/snooze_store_impl.dart';
import 'package:app/core/storage/shared_preferences_store.dart';
import 'package:app/features/reminders/data/datasources/plugin_phone_notifications.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/features/calendar_sync/domain/repositories/calendar_sync.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/push/domain/usecases/push_registration.dart';
import 'package:app/features/reminders/data/localized_reminder_texts.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/account/domain/usecases/profile_use_case.dart';
import 'package:app/features/appointments/domain/usecases/appointments_use_case.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/measurements/domain/repositories/measurements_repository.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/prayer_times/data/repositories/prayer_times_repository_impl.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/shell/presentation/widgets/app_shell.dart';
import 'package:crystal_navigation_bar/crystal_navigation_bar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../test/support/circles_fakes.dart';
import '../test/support/home_fakes.dart';
import '../test/support/phone_fakes.dart';
import '../test/support/widget_harness.dart' show OfflinePhotoRepository;
import 'smoke_fakes.dart';

const List<(String, String)> _tabs = <(String, String)>[
  ('tab.plan', Routes.plan),
  ('tab.record', Routes.record),
  ('tab.circle', Routes.circle),
  ('tab.today', Routes.today),
];

Future<void> _pumpApp(WidgetTester tester) async {
  AppRouter.router.go(Routes.today);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar')],
      path: 'assets/translations',
      startLocale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      saveLocale: false,
      child: Builder(
        builder: (BuildContext context) => MaterialApp.router(
          routerConfig: AppRouter.router,
          builder: (context, child) => AppDependencies(child: child!),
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

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
    (_) {},
  );
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final FakePhoneNotifications phone = FakePhoneNotifications();

  setUpAll(() async {
    await EasyLocalization.ensureInitialized();
    ensureTimeZones();
    final HomeFakeRepository home = HomeFakeRepository()
      ..response = Success(
        homeData(
          circles: const <CareCircleSummary>[
            CareCircleSummary(
              id: 'one',
              name: 'Circle one',
              canManageMedications: true,
            ),
          ],
        ),
      );
    final GetIt di = GetIt.I;
    di.registerSingleton<TokenStorage>(SmokeSignedInTokens());
    di.registerSingleton<AuthUseCase>(AuthUseCase(SmokeAuthRepository()));
    di.registerSingleton<MyCirclesUseCase>(MyCirclesUseCase(home));
    di.registerSingleton<ProfileUseCase>(
      ProfileUseCase(SmokeProfileRepository()),
    );
    final CirclesFakeRepository circles = CirclesFakeRepository();
    di.registerSingleton<CirclesUseCase>(CirclesUseCase(circles));
    di.registerSingleton<CircleRequestsUseCase>(CircleRequestsUseCase(circles));
    di.registerSingleton<MedicalFileUseCase>(MedicalFileUseCase(circles));
    di.registerSingleton<MedicationsUseCase>(
      MedicationsUseCase(SmokeMedicationsRepository()),
    );
    final SmokeMeasurementsRepository measurements =
        SmokeMeasurementsRepository();
    di.registerSingleton<MeasurementsRepository>(measurements);
    di.registerSingleton<MeasurementsUseCase>(
      MeasurementsUseCase(measurements),
    );
    di.registerSingleton<AppointmentsUseCase>(
      AppointmentsUseCase(SmokeAppointmentsRepository()),
    );
    di.registerSingleton<PhoneNotifications>(phone);
    di.registerSingleton<DoseReminders>(
      DoseReminders(
        di<MedicationsUseCase>(),
        phone,
        texts: const LocalizedReminderTexts(),
        measurements: di<MeasurementsUseCase>(),
        appointments: di<AppointmentsUseCase>(),
        store: const SharedPreferencesStore(),
        snoozeStore: const SnoozeStoreImpl(SharedPreferencesStore()),
      ),
    );
    di.registerSingleton<CalendarSync>(SmokeCalendarSync());
    di.registerSingleton<CalendarChoices>(CalendarChoices(di<CalendarSync>()));
    final FakeRemotePush remote = FakeRemotePush();
    di.registerSingleton<RemotePush>(remote);
    di.registerSingleton<PushRegistration>(
      PushRegistration(phone, remote: remote),
    );
    di.registerSingleton<PrayerTimesUseCase>(
      PrayerTimesUseCase(PrayerTimesRepositoryImpl(SmokePrayerTimes())),
    );
    di.registerSingleton<PhotoRepository>(OfflinePhotoRepository());
    di.registerSingleton<ShownCircleClock>(ShownCircleClock());
    di.registerSingleton<TaskSnoozer>(di<DoseReminders>());
    di.registerSingleton<LoadAccount>(
      LoadAccount(
        di<CirclesUseCase>(),
        di<CircleRequestsUseCase>(),
        di<MyCirclesUseCase>(),
      ),
    );
    di.registerSingleton<SaveAccountProfile>(
      SaveAccountProfile(di<ProfileUseCase>(), di<MyCirclesUseCase>()),
    );
    di.registerSingleton<DeleteAccount>(
      DeleteAccount(di<CirclesUseCase>(), di<AuthUseCase>()),
    );
    di.registerFactory<SignedInPhone>(
      () => SignedInPhone(
        di<MyCirclesUseCase>(),
        di<DoseReminders>(),
        di<CalendarSync>(),
        di<PushRegistration>(),
        di<PhotoRepository>(),
      ),
    );
    registerWeatherDependencies(di);
    registerHomeDependencies(di);
    registerOnboardingDependencies(di);
  });

  tearDownAll(() => GetIt.I.reset());

  testWidgets('each tab opens from the bottom bar', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    expect(find.byType(AppBottomBar), findsOneWidget);
    // iOS 26 draws Apple's own tab bar that a Flutter test cannot tap
    final bool flutterBar = find
        .byType(CrystalNavigationBar)
        .evaluate()
        .isNotEmpty;
    if (defaultTargetPlatform == TargetPlatform.android) {
      expect(flutterBar, isTrue);
    }

    for (final (String label, String path) in _tabs) {
      if (flutterBar) {
        await tester.tap(
          find
              .descendant(
                of: find.byType(AppBottomBar),
                matching: find.text(label.tr()),
              )
              .first,
        );
      } else {
        AppRouter.router.go(path);
      }
      await tester.pumpAndSettle();
      expect(AppRouter.router.routeInformationProvider.value.uri.path, path);
      expect(find.byType(AppBottomBar), findsOneWidget);
    }
  });

  testWidgets('the add sheet opens and the system back closes it', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final Finder medication = find.text('add.medication'.tr());
    expect(medication, findsNothing);

    await tester.tap(find.byTooltip('tab.add'.tr()));
    await tester.pumpAndSettle();
    expect(medication, findsOneWidget);

    await _systemBack(tester);
    expect(medication, findsNothing);
    expect(
      AppRouter.router.routeInformationProvider.value.uri.path,
      Routes.today,
    );
  });

  testWidgets('a reminder is scheduled on the phone', (
    WidgetTester tester,
  ) async {
    final PluginPhoneNotifications notifications = PluginPhoneNotifications();
    await notifications.initialize();
    const int id = 990001;
    await notifications.schedule(
      ScheduledNotification(
        id: id,
        at: DateTime.now().add(const Duration(hours: 1)),
        title: 'تفقُد',
        body: 'smoke',
        payload: 'smoke',
      ),
    );
    // iOS keeps a request only once notifications are allowed and a test cannot answer that
    if (defaultTargetPlatform == TargetPlatform.android) {
      expect((await notifications.pending())[id], 'smoke');
    }
    await notifications.cancel(id);
    expect((await notifications.pending()).containsKey(id), isFalse);
  });
}
