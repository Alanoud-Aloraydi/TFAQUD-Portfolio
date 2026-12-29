import 'package:app/app/app.dart';
import 'package:app/app/bootstrap.dart';
import 'package:app/app/services/crash_reports.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();
  await CrashReports.run(_startApp);
}

Future<void> _startApp() async {
  await bootstrap();
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar')],
      path: 'assets/translations',
      startLocale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      child: const MainApp(),
    ),
  );
}
