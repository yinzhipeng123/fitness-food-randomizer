import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/constants/app_constants.dart';
import '../presentation/controllers/app_controller.dart';
import '../presentation/pages/onboarding/onboarding_page.dart';
import '../presentation/pages/shell/main_shell_page.dart';
import '../presentation/theme/app_theme.dart';

class WhatToEatApp extends StatelessWidget {
  const WhatToEatApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const <Locale>[
            Locale('zh', 'CN'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: controller.profile.hasCompletedOnboarding
              ? MainShellPage(controller: controller)
              : OnboardingPage(controller: controller),
        );
      },
    );
  }
}
