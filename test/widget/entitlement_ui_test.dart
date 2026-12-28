import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:what_to_eat_today/app/app.dart';
import 'package:what_to_eat_today/app/app_dependencies.dart';
import 'package:what_to_eat_today/core/constants/app_constants.dart';
import 'package:what_to_eat_today/data/database/app_database.dart';
import 'package:what_to_eat_today/data/repositories/shared_prefs_entitlement_storage_repository.dart';
import 'package:what_to_eat_today/data/services/mock_purchase_service.dart';
import 'package:what_to_eat_today/domain/entities/entitlement.dart';
import 'package:what_to_eat_today/domain/entities/user_profile.dart';
import 'package:what_to_eat_today/domain/services/food_randomizer.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<AppDependencies> bootstrapTestApp({
    required DateTime Function() clock,
    required MockPurchaseService purchaseService,
    TrialRecord? initialTrialRecord,
    bool onboardingCompleted = true,
    bool debugToolsEnabled = true,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SharedPrefsEntitlementStorageRepository entitlementStorage =
        SharedPrefsEntitlementStorageRepository(prefs);
    if (initialTrialRecord != null) {
      await entitlementStorage.saveTrialRecord(initialTrialRecord);
    }

    final String seedJson = File(AppConstants.seedAssetPath).readAsStringSync();
    final AppDatabase db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      databasePathOverride: inMemoryDatabasePath,
    );
    final AppDependencies deps = await AppDependencies.bootstrap(
      databaseOverride: db,
      seedJsonOverride: seedJson,
      randomizerOverride: FoodRandomizer(random: Random(42)),
      entitlementStorageOverride: entitlementStorage,
      purchaseServiceOverride: purchaseService,
      clockOverride: clock,
      debugToolsEnabledOverride: debugToolsEnabled,
    );
    if (onboardingCompleted) {
      await deps.controller.completeOnboarding(const UserProfile());
    }
    return deps;
  }

  group('Trial Welcome, Mandatory Paywall Lock & Debug Isolation UI (T3.6-IAP-01)', () {
    testWidgets('shows TrialWelcomePage on first launch, starts 7-day trial only after tap, and displays remaining days on Home', (
      WidgetTester tester,
    ) async {
      final DateTime now = DateTime.utc(2026, 12, 27, 8, 0, 0);
      final MockPurchaseService mockStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final AppDependencies deps = await bootstrapTestApp(
        clock: () => now,
        purchaseService: mockStore,
        onboardingCompleted: true,
      );
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        WhatToEatApp(
          controller: deps.controller,
          entitlementController: deps.entitlementController,
        ),
      );
      await tester.pumpAndSettle();

      // Required first-launch trial disclosures shown; Home is blocked
      expect(find.text('欢迎使用「今天吃点啥」'), findsOneWidget);
      expect(find.textContaining('免费体验全部功能 7 天'), findsWidgets);
      expect(find.textContaining('无需绑定付款方式'), findsWidgets);
      expect(find.textContaining('不会自动扣费'), findsWidgets);
      expect(find.textContaining('到期后必须购买才能继续使用'), findsWidgets);
      expect(find.textContaining('一次性购买永久解锁'), findsWidgets);
      expect(find.text('今天吃什么？'), findsNothing);
      expect(deps.entitlementController.accessState, AccessState.notStarted);

      // Tapping start button begins 168h trial and enters Home with remaining banner
      await tester.tap(find.byKey(const Key('start_trial_button')));
      await tester.pumpAndSettle();

      expect(deps.entitlementController.accessState, AccessState.trialActive);
      expect(find.text('今天吃什么？'), findsOneWidget);
      expect(find.byKey(const Key('home_trial_status_bar')), findsOneWidget);
      expect(find.text('免费试用 · 剩余 7 天'), findsOneWidget);
    });

    testWidgets('hard-locks expired trial against back navigation, deep link routes, failed/canceled purchase, and unlocks with preserved data after purchase', (
      WidgetTester tester,
    ) async {
      DateTime now = DateTime.utc(2026, 12, 27, 8, 0, 0);
      final MockPurchaseService mockStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        mockProduct: const StoreProductInfo(
          id: 'com.yinzhipeng.fitnessfood.pro',
          title: '今天吃点啥 Pro',
          description: '永久解锁',
          formattedPrice: '¥28.00',
          rawPrice: 28.0,
          currencyCode: 'CNY',
          isStoreLive: true,
        ),
        clock: () => now,
      );
      final AppDependencies deps = await bootstrapTestApp(
        clock: () => now,
        purchaseService: mockStore,
        initialTrialRecord: TrialRecord(
          trialStartedAtUtc: now.subtract(const Duration(hours: 170)),
          lastObservedUtc: now,
          cumulativeElapsedMs: const Duration(hours: 170).inMilliseconds,
        ),
        debugToolsEnabled: false,
      );
      addTearDown(deps.dispose);

      // Seed existing user favorite & history prior to lock
      await deps.controller.toggleFavorite('food_salmon');
      await deps.controller.drawRandomFood();

      // Attempt launching with a deep link route "/home" while expired
      await tester.pumpWidget(
        WhatToEatApp(
          controller: deps.controller,
          entitlementController: deps.entitlementController,
          initialRoute: '/home',
        ),
      );
      await tester.pumpAndSettle();

      // Paywall completely intercepts Home; shows dynamic store price (not ¥1)
      expect(find.text('试用已结束'), findsOneWidget);
      expect(find.text('7 天免费体验已到期'), findsOneWidget);
      expect(find.text('一次性购买，永久使用'), findsOneWidget);
      expect(find.text('¥28.00'), findsOneWidget);
      expect(find.text('¥1'), findsNothing);
      expect(find.byKey(const Key('unlock_pro_button')), findsOneWidget);
      expect(find.byKey(const Key('restore_purchase_button')), findsOneWidget);
      expect(find.byKey(const Key('privacy_policy_button')), findsOneWidget);
      expect(find.text('今天吃什么？'), findsNothing);

      // Debug button MUST NOT exist when debugToolsEnabled=false (Release)
      expect(find.byKey(const Key('paywall_debug_button')), findsNothing);

      // System back button cannot dismiss the lock page
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('试用已结束'), findsOneWidget);
      expect(find.text('今天吃什么？'), findsNothing);

      // Privacy policy opens and returns strictly to paywall (never Home)
      await tester.tap(find.byKey(const Key('privacy_policy_button')));
      await tester.pumpAndSettle();
      expect(find.text('隐私政策与购买说明'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('试用已结束'), findsOneWidget);
      expect(find.text('今天吃什么？'), findsNothing);

      // Refusing / canceling purchase keeps paywall locked
      mockStore.nextPurchaseOutcome = MockPurchaseOutcome.cancel;
      await tester.tap(find.byKey(const Key('unlock_pro_button')));
      await tester.pumpAndSettle();
      expect(find.text('试用已结束'), findsOneWidget);
      expect(find.text('今天吃什么？'), findsNothing);

      // Successful purchase permanently unlocks Home with preserved favorites/history
      mockStore.nextPurchaseOutcome = MockPurchaseOutcome.succeed;
      await tester.tap(find.byKey(const Key('unlock_pro_button')));
      await tester.pumpAndSettle();
      expect(find.text('今天吃什么？'), findsOneWidget);
      expect(find.text('试用已结束'), findsNothing);
      expect(deps.controller.favoriteIds, contains('food_salmon'));
      expect(deps.controller.recentHistory, isNotEmpty);
    });

    testWidgets('locks user immediately out of FoodDetailPage when trial expires during background -> foreground resume', (
      WidgetTester tester,
    ) async {
      DateTime now = DateTime.utc(2026, 12, 27, 8, 0, 0);
      final MockPurchaseService mockStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final AppDependencies deps = await bootstrapTestApp(
        clock: () => now,
        purchaseService: mockStore,
        initialTrialRecord: TrialRecord(
          trialStartedAtUtc: now.subtract(const Duration(hours: 160)),
          lastObservedUtc: now,
          cumulativeElapsedMs: const Duration(hours: 160).inMilliseconds,
        ),
      );
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        WhatToEatApp(
          controller: deps.controller,
          entitlementController: deps.entitlementController,
        ),
      );
      await tester.pumpAndSettle();

      // Navigate deep into FoodDetailPage while trial is active
      await tester.tap(find.byKey(const Key('home_detail_button')));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsOneWidget);

      // App goes to background following Flutter's valid lifecycle transitions,
      // 12 hours pass (> 168h total), then app resumes.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      now = now.add(const Duration(hours: 12));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Detail page is immediately replaced by full-screen lock paywall
      expect(find.text('试用已结束'), findsOneWidget);
      expect(find.text('今天吃什么？'), findsNothing);
    });

    testWidgets('Debug panel exposes all 7 simulation actions and renders cleanly on 375x667 dark mode with 1.5x text scale', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final DateTime now = DateTime.utc(2026, 12, 27, 8, 0, 0);
      final MockPurchaseService mockStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final AppDependencies deps = await bootstrapTestApp(
        clock: () => now,
        purchaseService: mockStore,
        debugToolsEnabled: true,
      );
      addTearDown(deps.dispose);

      await deps.controller.updateProfile(
        deps.controller.profile.copyWith(
          themePreference: AppThemePreference.dark,
        ),
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 667),
            textScaler: TextScaler.linear(1.5),
            disableAnimations: true,
          ),
          child: WhatToEatApp(
            controller: deps.controller,
            entitlementController: deps.entitlementController,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open Debug sheet from TrialWelcomePage
      await tester.tap(find.byKey(const Key('welcome_debug_button')));
      await tester.pumpAndSettle();
      expect(find.text('模拟首次安装'), findsOneWidget);
      expect(find.text('模拟试用第 1 天'), findsOneWidget);
      expect(find.text('模拟试用第 6 天'), findsOneWidget);
      expect(find.text('模拟试用到期'), findsOneWidget);
      expect(find.text('模拟购买成功'), findsOneWidget);
      expect(find.text('模拟购买失败'), findsOneWidget);
      expect(find.text('模拟恢复购买'), findsOneWidget);

      // Switch to Day 6 -> Home shows remaining 2 days without overflow
      await tester.ensureVisible(find.byKey(const Key('debug_sim_trial_day6')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('debug_sim_trial_day6')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('免费试用 · 剩余 2 天'), findsOneWidget);

      // Switch to Expired via Profile Debug panel -> Paywall renders cleanly at 375x667 1.5x dark
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_debug_panel_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('profile_debug_panel_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile_debug_panel_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('debug_sim_trial_expired')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('debug_sim_trial_expired')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('试用已结束'), findsOneWidget);

      // Simulate purchase failure -> error banner shown, stays locked
      await tester.tap(find.byKey(const Key('paywall_debug_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('debug_sim_purchase_failure')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('debug_sim_purchase_failure')));
      await tester.pumpAndSettle();
      expect(find.text('试用已结束'), findsOneWidget);
      expect(find.byKey(const Key('paywall_error_banner')), findsOneWidget);

      // Simulate restore purchase -> unlocks MainShellPage preserving active Profile tab
      await tester.tap(find.byKey(const Key('paywall_debug_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('debug_sim_restore_purchase')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('debug_sim_restore_purchase')));
      await tester.pumpAndSettle();
      expect(find.text('试用已结束'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_entitlement_status')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('永久 Pro 已解锁（Debug 模拟）'), findsOneWidget);

      await tester.tap(find.text('随机'));
      await tester.pumpAndSettle();
      expect(find.text('今天吃什么？'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
