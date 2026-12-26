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
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/food_nutrition_state.dart';
import 'package:what_to_eat_today/domain/services/food_randomizer.dart';
import 'package:what_to_eat_today/presentation/theme/app_theme.dart';
import 'package:what_to_eat_today/presentation/widgets/food_image.dart';

Food _buildSyntheticFood({
  required String id,
  required String nameZh,
  required String nameEn,
  required String imagePath,
}) {
  return Food(
    id: id,
    nameZh: nameZh,
    nameEn: nameEn,
    aliases: const <String>['测试别名'],
    primaryCategoryId: 'vegetable',
    portionGroup: PortionGroup.vegetable,
    nutritionTags: const <String>['high_fiber'],
    imagePath: imagePath,
    imageLicense: 'Test Asset',
    ediblePart: '可食部',
    defaultStateCode: 'raw',
    oneLineBenefit: '适合日常均衡饮食参考。',
    keyVitamins: const <String>['维生素C'],
    keyMinerals: const <String>['钾'],
    featuredNutrients: const <String>['膳食纤维'],
    whyRecommended: '营养密度较高。',
    bodyBenefits: '支持日常膳食均衡。',
    fitnessValue: '便于搭配训练期饮食。',
    eatingSuggestions: '清蒸或水煮即可。',
    precautions: '注意清洗干净。',
    allergens: const <String>[],
    dataSource: 'USDA FoodData Central',
    dataVersion: '2.0.0-batch50',
    lastVerifiedDate: '2026-12-27',
    reviewStatus: ReviewStatus.approved,
    states: <FoodNutritionState>[
      FoodNutritionState(
        id: '${id}__raw',
        foodId: id,
        stateCode: 'raw',
        stateLabel: '生重',
        weightBasisLabel: '生重',
        yieldFromBase: 1.0,
        energyKcal: 34,
        proteinG: 2.8,
        fatG: 0.4,
        carbsG: 6.6,
        fiberG: 2.6,
        typicalServingMinG: 150,
        typicalServingMaxG: 250,
      ),
    ],
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('FoodImage offline asset loading and missing-image fallback [T4.1-FOOD-01]', () {
    testWidgets('loads real offline WebP asset without fallback overlay', (
      WidgetTester tester,
    ) async {
      final Food realPhotoFood = _buildSyntheticFood(
        id: 'food_chicken_breast',
        nameZh: '鸡胸肉',
        nameEn: 'Chicken Breast',
        imagePath: 'assets/images/foods/food_chicken_breast.webp',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  width: 320,
                  height: 200,
                  child: FoodImage(
                    food: realPhotoFood,
                    categoryLabel: '肉禽蛋',
                  ),
                ),
                SizedBox(
                  width: 78,
                  height: 78,
                  child: FoodImage(
                    food: realPhotoFood,
                    categoryLabel: '肉禽蛋',
                    compact: true,
                    borderRadius: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Decode real offline WebP asset from rootBundle with zero network access.
      final BuildContext ctx = tester.element(find.byType(Scaffold));
      await tester.runAsync(() async {
        await precacheImage(
          AssetImage(realPhotoFood.imageAsset),
          ctx,
        );
      });
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsNWidgets(2));
      expect(
        find.byKey(const Key('food_image_fallback_food_chicken_breast')),
        findsNothing,
      );
      expect(find.textContaining('默认图'), findsNothing);
      expect(find.textContaining('占位图'), findsNothing);
    });

    testWidgets('falls back gracefully without crashing when imageAsset is missing', (
      WidgetTester tester,
    ) async {
      final Food missingPhotoFood = _buildSyntheticFood(
        id: 'food_missing_photo_case',
        nameZh: '缺失图片测试食材',
        nameEn: 'Missing Photo Test',
        imagePath: 'assets/images/foods/nonexistent_asset_404.webp',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  width: 320,
                  height: 200,
                  child: FoodImage(
                    food: missingPhotoFood,
                    categoryLabel: '蔬菜',
                  ),
                ),
                SizedBox(
                  width: 78,
                  height: 78,
                  child: FoodImage(
                    food: missingPhotoFood,
                    categoryLabel: '蔬菜',
                    compact: true,
                    borderRadius: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Let AssetBundle attempt to resolve the missing key and trigger errorBuilder.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('food_image_fallback_food_missing_photo_case')),
        findsNWidgets(2),
      );
      expect(find.text('蔬菜 · 默认图'), findsOneWidget);
      expect(find.text('缺失图片测试食材'), findsNWidgets(2));
    });

    testWidgets('renders placeholder cleanly for pending-photo foods in full and compact modes', (
      WidgetTester tester,
    ) async {
      final Food placeholderFood = _buildSyntheticFood(
        id: 'food_spinach',
        nameZh: '菠菜',
        nameEn: 'Spinach',
        imagePath: AppConstants.placeholderImagePath,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  width: 320,
                  height: 200,
                  child: FoodImage(
                    food: placeholderFood,
                    categoryLabel: '蔬菜',
                  ),
                ),
                SizedBox(
                  width: 78,
                  height: 78,
                  child: FoodImage(
                    food: placeholderFood,
                    categoryLabel: '蔬菜',
                    compact: true,
                    borderRadius: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('food_image_fallback_food_spinach')),
        findsNWidgets(2),
      );
      expect(find.text('蔬菜 · 占位图'), findsOneWidget);
    });
  });

  group('Stage B 50-food catalog UI, real thumbnails, long name wrapping & Favorites sheet [T4.1-FOOD-01]', () {
    testWidgets('shows 50 foods in Library, real thumbnails in Favorites sheet, and handles long names on 375x667 at 1.5x scale', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final String seedJson = File(AppConstants.seedAssetPath).readAsStringSync();
      final AppDatabase db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        databasePathOverride: inMemoryDatabasePath,
      );
      final AppDependencies deps = await AppDependencies.bootstrap(
        databaseOverride: db,
        seedJsonOverride: seedJson,
        randomizerOverride: FoodRandomizer(random: Random(7)),
        purchaseServiceOverride: MockPurchaseService(
          entitlementSource: EntitlementSource.storeKitVerified,
        ),
      );
      addTearDown(deps.dispose);

      await deps.entitlementController.startSevenDayTrial();
      await deps.controller.completeOnboarding(deps.controller.profile);
      await deps.controller.toggleFavorite('food_extra_virgin_olive_oil');
      await deps.controller.toggleFavorite('food_chicken_breast');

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

      // Library shows all 50 foods and supports searching long-name Stage B food by alias
      await tester.tap(find.text('食材库'));
      await tester.pumpAndSettle();
      expect(find.text('共 50 种匹配食材'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.enterText(
        find.byKey(const Key('library_search_field')),
        '橄榄油',
      );
      await tester.pumpAndSettle();
      expect(find.text('共 1 种匹配食材'), findsOneWidget);
      expect(find.text('特级初榨橄榄油'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Favorites tab shows both favorited foods and random sheet renders FoodImage cleanly
      await tester.tap(find.text('收藏'));
      await tester.pumpAndSettle();
      expect(find.text('特级初榨橄榄油'), findsWidgets);
      expect(find.text('鸡胸肉'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('favorites_random_button')));
      await tester.pumpAndSettle();
      expect(find.text('从收藏中为你抽中'), findsOneWidget);
      expect(find.byType(FoodImage), findsWidgets);
      expect(tester.takeException(), isNull);

      Navigator.of(tester.element(find.text('从收藏中为你抽中'))).pop();
      await tester.pumpAndSettle();
    });
  });
}
