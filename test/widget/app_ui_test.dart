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
import 'package:what_to_eat_today/data/services/mock_purchase_service.dart';
import 'package:what_to_eat_today/domain/entities/entitlement.dart';
import 'package:what_to_eat_today/domain/entities/user_profile.dart';
import 'package:what_to_eat_today/domain/services/food_randomizer.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<AppDependencies> createTestDependencies({
    bool startTrial = true,
    bool onboardingCompleted = true,
    UserProfile? initialProfile,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final String seedJson = File(AppConstants.seedAssetPath).readAsStringSync();
    final AppDatabase db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      databasePathOverride: inMemoryDatabasePath,
    );
    final AppDependencies deps = await AppDependencies.bootstrap(
      databaseOverride: db,
      seedJsonOverride: seedJson,
      randomizerOverride: FoodRandomizer(random: Random(42)),
      purchaseServiceOverride: MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
      ),
    );
    if (startTrial) {
      await deps.entitlementController.startSevenDayTrial();
    }
    if (initialProfile != null) {
      await deps.controller.updateProfile(
        initialProfile.copyWith(hasCompletedOnboarding: onboardingCompleted),
      );
    } else if (onboardingCompleted) {
      await deps.controller.completeOnboarding(deps.controller.profile);
    }
    return deps;
  }

  group('End-to-end UI, offline startup, theme, small screen & text scale', () {
    testWidgets('offline trial start + onboarding completes into home and supports random, favorite, library alias search, and detail state switch', (
      WidgetTester tester,
    ) async {
      final AppDependencies deps = await createTestDependencies(
        startTrial: false,
        onboardingCompleted: false,
      );
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        WhatToEatApp(
          controller: deps.controller,
          entitlementController: deps.entitlementController,
        ),
      );
      await tester.pumpAndSettle();

      // First-launch 7-day trial welcome page shown before onboarding
      expect(find.text('欢迎使用「今天吃点啥」'), findsOneWidget);
      await tester.tap(find.byKey(const Key('start_trial_button')));
      await tester.pumpAndSettle();

      // Onboarding shown after starting 7-day trial
      expect(find.text('定制你的参考食用量'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_submit_button')));
      await tester.pumpAndSettle();

      // Random home page shown
      expect(find.text('今天吃什么？'), findsOneWidget);
      expect(find.text('随机一个'), findsOneWidget);

      // Rapid consecutive taps work without blocking
      await tester.tap(find.byKey(const Key('random_draw_button')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.byKey(const Key('random_draw_button')));
      await tester.pumpAndSettle();

      // Favorite current item from Home
      await tester.tap(find.byKey(const Key('home_favorite_button')));
      await tester.pumpAndSettle();
      expect(deps.controller.favoriteIds.length, 1);

      // Open Food Detail Page and verify scrolled sections
      await tester.tap(find.byKey(const Key('home_detail_button')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('个性化单次参考食用量'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('个性化单次参考食用量'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('为什么推荐吃它？'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('为什么推荐吃它？'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('数据来源与核验记录'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('数据来源与核验记录'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Switch to Library tab and search by alias ("地瓜" -> "红薯"), then verify raw/cooked switch
      await tester.tap(find.text('食材库'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('library_search_field')),
        '地瓜',
      );
      await tester.pumpAndSettle();
      expect(find.text('共 1 种匹配食材'), findsOneWidget);
      expect(find.text('红薯'), findsWidgets);
      await tester.tap(find.text('红薯').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('熟重'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('熟重'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('熟重'));
      await tester.pumpAndSettle();
      expect(find.textContaining('清蒸去皮熟重'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Switch to Favorites tab and draw from favorites
      await tester.tap(find.text('收藏'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('favorites_random_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('favorites_random_button')));
      await tester.pumpAndSettle();
      expect(find.text('从收藏中为你抽中'), findsOneWidget);
      Navigator.of(tester.element(find.text('从收藏中为你抽中'))).pop();
      await tester.pumpAndSettle();

      // Switch to Profile tab
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      expect(find.text('身体基础数据'), findsOneWidget);
    });

    testWidgets('shows friendly empty state when all foods in selected category are filtered out', (
      WidgetTester tester,
    ) async {
      final AppDependencies deps = await createTestDependencies(
        initialProfile: const UserProfile(
          allergens: <String>['tree_nut', 'peanut', 'sesame'],
          excludedFoodIds: <String>[
            'food_chia_seed',
            'food_pumpkin_seed',
            'food_flaxseed',
            'food_hemp_hearts',
            'food_sunflower_seed',
            'food_watermelon_seed_kernel',
          ],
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

      // Scroll category bar if needed and tap "坚果" (tree nuts filtered by allergen + seeds excluded -> empty state)
      await tester.ensureVisible(find.text('坚果'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('坚果'));
      await tester.pumpAndSettle();

      expect(find.text('当前分类没有可推荐的食材'), findsOneWidget);
      expect(find.text('切换到「全部」分类'), findsOneWidget);
    });

    testWidgets('renders cleanly in dark mode, small screen (375x667), 1.5x text scaling, and reduced motion with zero overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final AppDependencies deps = await createTestDependencies(
        initialProfile: const UserProfile(
          themePreference: AppThemePreference.dark,
        ),
      );
      addTearDown(deps.dispose);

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
      expect(find.text('今天吃什么？'), findsOneWidget);

      // Verify switching across all 4 tabs produces zero overflow exceptions
      for (final String tabLabel in <String>['食材库', '收藏', '我的', '随机']) {
        await tester.tap(find.text(tabLabel));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // Open detail page under dark mode + small screen + 1.5x font scale
      await tester.tap(find.byKey(const Key('home_detail_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('pork tenderloin detail page updates portion and dynamic copy across goals without false conservative mode for 28yo adult [T4.2-NUTRITION-01]', (
      WidgetTester tester,
    ) async {
      final AppDependencies deps = await createTestDependencies(
        initialProfile: const UserProfile(
          weightKg: 68,
          heightCm: 172,
          age: 28,
          sex: BiologicalSex.male,
          fitnessGoal: FitnessGoal.muscleGain,
          weeklyWorkouts: 3,
          activityLevel: ActivityLevel.moderate,
          mealsPerDay: 3,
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

      // Open Library -> search 猪里脊 -> open FoodDetailPage under muscleGain
      await tester.tap(find.text('食材库'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('library_search_field')),
        '猪里脊',
      );
      await tester.pumpAndSettle();
      expect(find.text('共 1 种匹配食材'), findsOneWidget);
      await tester.tap(find.text('猪里脊').last);
      await tester.pumpAndSettle();

      // Scroll portion card into view and verify 28yo healthy adult NEVER sees conservative/age-range warning on pork tenderloin
      await tester.scrollUntilVisible(
        find.text('个性化单次参考食用量'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('特殊人群保守参考模式'), findsNothing);
      expect(find.textContaining('18–65'), findsNothing);
      expect(find.textContaining('约 135 g'), findsWidgets);

      await tester.scrollUntilVisible(
        find.textContaining('【增肌定位：核心蛋白构建】'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('【增肌定位：核心蛋白构建】'), findsOneWidget);

      // Switch user goal to fatLoss and verify live dynamic recalculation of portion & fitness copy
      await deps.controller.updateProfile(
        deps.controller.profile.copyWith(fitnessGoal: FitnessGoal.fatLoss),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('【减脂定位：优先守住瘦体重与饱腹感】'), findsOneWidget);
      expect(find.textContaining('【增肌定位：核心蛋白构建】'), findsNothing);
      expect(find.textContaining('特殊人群保守参考模式'), findsNothing);

      // Go back to Profile tab and verify live Daily Nutrition Targets card & sex chips render cleanly
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile_sex_male')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_daily_targets_card')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('profile_daily_targets_card')), findsOneWidget);
      expect(find.textContaining('基础代谢 BMR'), findsOneWidget);
      expect(find.textContaining('总消耗 TDEE'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('profile_safety_mode_banner')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('当前适用标准健康成年人动态计算'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
