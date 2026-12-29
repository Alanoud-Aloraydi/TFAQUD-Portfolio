import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final DateTime noonInRiyadh = DateTime.utc(2026, 11, 9, 9);

class TestTranslations extends AssetLoader {
  const TestTranslations();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File('$path/ar.json').readAsStringSync())
          as Map<String, dynamic>;
}

class OfflinePhotoRepository implements PhotoRepository {
  @override
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  @override
  Future<Result<Uint8List?, Failure>> load(PhotoRef photo) async =>
      const Success(null);

  @override
  Future<Result<void, Failure>> save(PhotoRef photo, Uint8List bytes) async =>
      const Success(null);

  @override
  Future<Result<void, Failure>> remove(PhotoRef photo) async =>
      const Success(null);

  @override
  Future<Result<void, Failure>> chooseAvatar(
    PhotoRef photo,
    String code,
  ) async => const Success(null);

  @override
  void invalidateCache() {}

  @override
  Future<void> forget() async {}
}

Future<void> initTestLocalization() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  AppCalendar.choice.value = DateCalendar.gregorian;
  await EasyLocalization.ensureInitialized();
}

Future<void> pumpArabic(
  WidgetTester tester, {
  Widget? home,
  RouterConfig<Object>? router,
  PatientClock? clock,
  PhotoRepository? photos,
}) async {
  assert((home == null) != (router == null), 'give a home or a router');
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final PatientClock patient =
      clock ?? PatientClock('Asia/Riyadh', clock: () => noonInRiyadh);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar')],
      startLocale: const Locale('ar'),
      path: 'assets/translations',
      assetLoader: const TestTranslations(),
      child: RepositoryProvider<PhotoRepository>.value(
        value: photos ?? OfflinePhotoRepository(),
        child: Builder(
          builder: (context) => PatientClockScope(
            clock: patient,
            child: router == null
                ? MaterialApp(
                    theme: AppTheme.lightTheme,
                    locale: context.locale,
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    home: home,
                  )
                : MaterialApp.router(
                    theme: AppTheme.lightTheme,
                    locale: context.locale,
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    routerConfig: router,
                  ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
