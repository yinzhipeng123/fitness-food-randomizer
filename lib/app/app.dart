import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/constants/app_constants.dart';
import '../domain/entities/entitlement.dart';
import '../presentation/controllers/app_controller.dart';
import '../presentation/controllers/entitlement_controller.dart';
import '../presentation/pages/entitlement/entitlement_checking_page.dart';
import '../presentation/pages/entitlement/trial_expired_paywall_page.dart';
import '../presentation/pages/entitlement/trial_welcome_page.dart';
import '../presentation/pages/onboarding/onboarding_page.dart';
import '../presentation/pages/shell/main_shell_page.dart';
import '../presentation/theme/app_theme.dart';

class WhatToEatApp extends StatefulWidget {
  const WhatToEatApp({
    super.key,
    required this.controller,
    required this.entitlementController,
    this.initialRoute,
  });

  final AppController controller;
  final EntitlementController entitlementController;
  final String? initialRoute;

  @override
  State<WhatToEatApp> createState() => _WhatToEatAppState();
}

class _WhatToEatAppState extends State<WhatToEatApp>
    with WidgetsBindingObserver {
  Timer? _expiryCheckTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.entitlementController.addListener(_scheduleExpiryCheckIfNeeded);
    _scheduleExpiryCheckIfNeeded();
  }

  @override
  void didUpdateWidget(covariant WhatToEatApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entitlementController != widget.entitlementController) {
      oldWidget.entitlementController.removeListener(
        _scheduleExpiryCheckIfNeeded,
      );
      widget.entitlementController.addListener(_scheduleExpiryCheckIfNeeded);
      _scheduleExpiryCheckIfNeeded();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.entitlementController.onAppLifecycleChanged(state);
  }

  void _scheduleExpiryCheckIfNeeded() {
    _expiryCheckTimer?.cancel();
    _expiryCheckTimer = null;

    final EntitlementSnapshot snap = widget.entitlementController.snapshot;
    if (snap.accessState != AccessState.trialActive) {
      return;
    }

    // Schedule an automatic foreground check when the trial is due to expire
    // (capped at 15 minutes per tick so long-lived sessions stay accurate).
    final Duration remaining = snap.remainingTrialDuration;
    final Duration nextDelay = remaining <= const Duration(minutes: 15)
        ? (remaining + const Duration(milliseconds: 200))
        : const Duration(minutes: 15);

    _expiryCheckTimer = Timer(nextDelay, () {
      if (!mounted) return;
      widget.entitlementController.refreshAccessState(reverifyStore: false);
    });
  }

  @override
  void dispose() {
    _expiryCheckTimer?.cancel();
    widget.entitlementController.removeListener(_scheduleExpiryCheckIfNeeded);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _buildMainRoot() {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        return widget.controller.profile.hasCompletedOnboarding
            ? MainShellPage(
                controller: widget.controller,
                entitlementController: widget.entitlementController,
              )
            : OnboardingPage(controller: widget.controller);
      },
    );
  }

  Widget _buildGateScreen(AccessState state) {
    return switch (state) {
      AccessState.entitlementChecking => const EntitlementCheckingPage(),
      AccessState.notStarted => TrialWelcomePage(
        entitlementController: widget.entitlementController,
      ),
      AccessState.trialExpired => TrialExpiredPaywallPage(
        entitlementController: widget.entitlementController,
      ),
      AccessState.trialActive ||
      AccessState.proUnlocked => const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.controller,
        widget.entitlementController,
      ]),
      builder: (BuildContext context, _) {
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.controller.themeMode,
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
          initialRoute: widget.initialRoute,
          onGenerateInitialRoutes: (String initialRoute) {
            return <Route<dynamic>>[
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: '/'),
                builder: (_) => _buildMainRoot(),
              ),
            ];
          },
          onGenerateRoute: (RouteSettings settings) {
            return MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/'),
              builder: (_) => _buildMainRoot(),
            );
          },
          onUnknownRoute: (RouteSettings settings) {
            return MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/'),
              builder: (_) => _buildMainRoot(),
            );
          },
          builder: (BuildContext context, Widget? child) {
            final AccessState state = widget.entitlementController.accessState;
            if (!state.canAccessMainApp) {
              // Physically replace the main app Navigator so deep links,
              // previously pushed detail routes, back buttons, and swipe
              // gestures cannot reach Home while NOT_STARTED, CHECKING, or
              // TRIAL_EXPIRED.
              return Navigator(
                key: ValueKey<String>('entitlement_gate_${state.name}'),
                pages: <Page<void>>[
                  MaterialPage<void>(
                    key: ValueKey<String>('entitlement_gate_page_${state.name}'),
                    child: _buildGateScreen(state),
                  ),
                ],
                onDidRemovePage: (Page<Object?> page) {},
              );
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
