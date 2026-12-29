import 'package:app/app/router/app_router.dart';
import 'package:app/app/widgets/app_scopes.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/loading/launch_curtain.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: AppRouter.router,
      builder: (context, child) =>
          AppScopes(child: LaunchCurtain(child: child!)),
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      themeMode: ThemeMode.light,
      theme: AppTheme.lightTheme,
      highContrastTheme: AppTheme.highContrastTheme,
      debugShowCheckedModeBanner: false,
    );
  }
}
