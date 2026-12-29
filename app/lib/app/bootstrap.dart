import 'package:app/core/media/photo_repository.dart';
import 'package:app/features/onboarding/di/onboarding_dependencies.dart';
import 'package:app/core/media/private_photo_repository.dart';
import 'package:app/core/storage/key_value_store.dart';
import 'package:app/core/storage/shared_preferences_store.dart';
import 'package:app/core/utils/device_zone.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/features/calendar_sync/di/calendar_sync_dependencies.dart';
import 'package:app/features/push/di/push_dependencies.dart';
import 'package:app/features/reminders/di/reminders_dependencies.dart';
import 'package:app/features/snoozes/di/snoozes_dependencies.dart';
import 'package:app/features/weather/di/weather_dependencies.dart';

import 'dart:async';
import 'dart:io';

import 'package:app/app/services/app_accessibility.dart';
import 'package:app/core/theme/materials/native_glass.dart';
import 'package:app/features/reminders/domain/repositories/phone_notifications.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/reminders/domain/usecases/reminders_enabled.dart';
import 'package:app/features/push/domain/repositories/remote_push.dart';
import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/network/api_error_body.dart';
import 'package:app/core/network/auth_interceptor.dart';
import 'package:app/core/media/photo_disk.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/private_files.dart';
import 'package:app/core/storage/local_keys_service.dart';
import 'package:app/core/storage/token_storage.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:app/features/account/di/account_dependencies.dart';
import 'package:app/features/appointments/di/appointments_dependencies.dart';
import 'package:app/features/auth/di/auth_dependencies.dart';
import 'package:app/features/circles/di/circles_dependencies.dart';
import 'package:app/features/home/di/home_dependencies.dart';
import 'package:app/features/measurements/di/measurements_dependencies.dart';
import 'package:app/features/medications/di/medications_dependencies.dart';
import 'package:app/features/prayer_times/di/prayer_times_dependencies.dart';
import 'package:app/features/simplified_mode/di/simplified_mode_dependencies.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> bootstrap() async {
  await EasyLocalization.ensureInitialized();
  // Before GetStorage.init since that makes the file this looks for
  await FreshInstall.check();
  await GetStorage.init();
  await NativeGlass.detect();
  await AppAccessibility.initialize();
  await AppCalendar.restore();
  ensureTimeZones();
  await configureDependencies();
  if (FreshInstall.firstStart) {
    await LeftoverSignIn(GetIt.I<TokenStorage>(), Dio(buildApiOptions())).end();
  }
  // Early so the tap on a reminder that opened the app is not lost
  await GetIt.I<PhoneNotifications>().initialize();
  // After the phone's own reminders so both keep answering iOS notification taps
  await GetIt.I<RemotePush>().initialize();
  final RemindersEnabled reminders = GetIt.I<DoseReminders>().enabled;
  reminders.on.changes.listen(
    (bool wanted) => unawaited(GetIt.I<RemotePush>().setWanted(wanted)),
  );
}

/// iOS deletes the app's files on uninstall but keeps the Keychain so a reinstall would open signed in
abstract final class FreshInstall {
  static const String _markKey = 'install_started';

  static const String _olderBuildsFile = 'GetStorage.gs';

  static bool _firstStart = false;

  static bool get firstStart => _firstStart;

  /// When it cannot tell no one is signed out by mistake
  static Future<void> check({
    Future<bool> Function()? olderBuildStarted,
  }) async {
    _firstStart = false;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_markKey) ?? false) return;
      final bool updated = await (olderBuildStarted ?? _olderBuildStarted)();
      await prefs.setBool(_markKey, true);
      _firstStart = !updated;
    } catch (_) {}
  }

  static Future<bool> _olderBuildStarted() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    return File('${documents.path}/$_olderBuildsFile').exists();
  }
}

Future<void> configureDependencies() async {
  final GetIt getIt = GetIt.instance;
  _registerCore(getIt);
  registerAuthDependencies(getIt);
  registerAccountDependencies(getIt);
  registerOnboardingDependencies(getIt);
  registerHomeDependencies(getIt);
  registerCirclesDependencies(getIt);
  registerMedicationsDependencies(getIt);
  registerWeatherDependencies(getIt);
  registerPrayerTimesDependencies(getIt);
  registerMeasurementsDependencies(getIt);
  registerAppointmentsDependencies(getIt);
  registerSnoozesDependencies(getIt);
  registerRemindersDependencies(
    getIt,
    pushTaps: () => getIt<RemotePush>().taps,
  );
  registerCalendarSyncDependencies(getIt);
  registerPushDependencies(getIt);
  registerSimplifiedModeDependencies(getIt);
}

void _registerCore(GetIt getIt) {
  getIt.registerLazySingleton<GetStorage>(GetStorage.new);
  getIt.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(aOptions: AndroidOptions()),
  );
  getIt.registerLazySingleton<TokenStorage>(
    () => SecureTokenStorage(
      getIt<FlutterSecureStorage>(),
      getIt<LocalKeysService>(),
    ),
  );
  getIt.registerLazySingleton<AuthInterceptor>(
    () => AuthInterceptor(getIt<TokenStorage>()),
  );
  getIt.registerLazySingleton<DioClient>(
    () => DioClient(getIt<AuthInterceptor>()),
  );
  getIt.registerLazySingleton<PrivateFiles>(
    () => PrivateFiles(getIt<DioClient>()),
  );
  getIt.registerSingleton<LocalKeysService>(LocalKeysService());
  getIt.registerLazySingleton<KeyValueStore>(SharedPreferencesStore.new);
  getIt.registerLazySingleton<ShownCircleClock>(ShownCircleClock.new);
  getIt.registerLazySingleton<PhotoRepository>(
    () => PrivatePhotoRepository(
      getIt<DioClient>(),
      getIt<PrivateFiles>(),
      PhotoDisk(),
      getIt<TokenStorage>(),
    ),
  );
  getIt.registerLazySingleton<DeviceZone>(PluginDeviceZone.new);
}

class LeftoverSignIn {
  /// api has no sign-in interceptor so nothing renews or keeps these old tokens
  LeftoverSignIn(this._tokens, this._api);

  final TokenStorage _tokens;
  final Dio _api;
  Future<void> _server = Future<void>.value();

  @visibleForTesting
  Future<void> get serverSignOut => _server;

  Future<void> end() async {
    final String? access;
    final String? refresh;
    try {
      access = await _tokens.readAccessToken();
      refresh = await _tokens.readRefreshToken();
      if (refresh == null || refresh.isEmpty) return;
      await _tokens.clear();
    } on TokenStorageException {
      return;
    }
    _server = _signOut(access, refresh);
    unawaited(_server);
  }

  Future<void> _signOut(String? access, String refresh) async {
    try {
      if (access != null && access.isNotEmpty) {
        try {
          await _post(access);
          return;
        } on DioException catch (error) {
          final String? code = apiErrorCode(error.response?.data);
          if (code != ApiErrorCodes.accessTokenExpired) return;
        }
      }
      final Response<dynamic> renewed = await _api.post<dynamic>(
        AuthEndpoints.refreshToken,
        data: <String, String>{'refresh_token': refresh},
      );
      final Object? body = renewed.data;
      final Object? token = body is Map ? body['access_token'] : null;
      if (token is String && token.isNotEmpty) await _post(token);
    } on Exception {
      // Offline or already signed out so the server ends it by itself
    }
  }

  Future<void> _post(String access) => _api.post<void>(
    AuthEndpoints.signOut,
    options: Options(
      headers: <String, String>{'Authorization': 'Bearer $access'},
    ),
  );
}
