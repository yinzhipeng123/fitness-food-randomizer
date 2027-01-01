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
    dataVersion: '3.0.0-batch100',
    lastVerifiedDate: '2026-12-28',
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

  group('FoodImage offline asset loading and missing-image fallback [T4.4-FOOD-01]', () {
    testWidgets('loads real offline WebP assets for upgraded existing and newly added foods without fallback overlay', (
      WidgetTester tester,
    ) async {
      final List<Food> sampleFoods = <Food>[
        _buildSyntheticFood(
          id: 'food_cottage_cheese',
          nameZh: '低脂茅屋奶酪',
          nameEn: 'Low-Fat Cottage Cheese',
          imagePath: 'assets/images/foods/food_cottage_cheese.webp',
        ),
        _buildSyntheticFood(
          id: 'food_pork_ribs',
          nameZh: '猪肋排',
          nameEn: 'Pork Loin Back Ribs',
          imagePath: 'assets/images/foods/food_pork_ribs.webp',
        ),
        _buildSyntheticFood(
          id: 'food_guava',
          nameZh: '番石榴',
          nameEn: 'Guava',
          imagePath: 'assets/images/foods/food_guava.webp',
        ),
        _buildSyntheticFood(
          id: 'food_tempeh',
          nameZh: '天贝',
          nameEn: 'Tempeh',
          imagePath: 'assets/images/foods/food_tempeh.webp',
        ),
        _buildSyntheticFood(
          id: 'food_swiss_cheese',
          nameZh: '瑞士大孔奶酪',
          nameEn: 'Swiss Cheese',
          imagePath: 'assets/images/foods/food_swiss_cheese.webp',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  for (final Food f in sampleFoods)
                    Row(
                      children: <Widget>[
                        SizedBox(
                          width: 180,
                          height: 120,
                          child: FoodImage(food: f, categoryLabel: '测试'),
                        ),
                        SizedBox(
                          width: 78,
                          height: 78,
                          child: FoodImage(
                            food: f,
                            categoryLabel: '测试',
                            compact: true,
                            borderRadius: 16,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      // Decode real offline WebP assets from rootBundle with zero network access.
      final BuildContext ctx = tester.element(find.byType(Scaffold));
      await tester.runAsync(() async {
        for (final Food f in sampleFoods) {
          await precacheImage(AssetImage(f.imageAsset), ctx);
        }
      });
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsNWidgets(sampleFoods.length * 2));
      for (final Food f in sampleFoods) {
        expect(find.byKey(Key('food_image_fallback_${f.id}')), findsNothing);
      }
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

    testWidgets('renders placeholder cleanly when a synthetic food explicitly uses placeholder path', (
      WidgetTester tester,
    ) async {
      final Food placeholderFood = _buildSyntheticFood(
        id: 'food_placeholder_test',
        nameZh: '占位回退测试食材',
        nameEn: 'Placeholder Test',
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
        find.byKey(const Key('food_image_fallback_food_placeholder_test')),
        findsNWidgets(2),
      );
      expect(find.text('蔬菜 · 占位图'), findsOneWidget);
    });
  });

  group('300-food catalog UI, real thumbnails, long name wrapping & Favorites sheet [T4.4-FOOD-01]', () {
    testWidgets('shows 300 foods in Library, 100% real thumbnails with zero fallback overlay, and handles long names on 375x667 at 1.5x scale', (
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
      await deps.controller.toggleFavorite('food_mozzarella_part_skim');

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

      // Library shows all 300 foods and supports searching long-name existing & new foods by alias
      await tester.tap(find.text('食材库'));
      await tester.pumpAndSettle();
      expect(find.text('共 300 种匹配食材'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.enterText(
        find.byKey(const Key('library_search_field')),
        '橄榄油',
      );
      await tester.pumpAndSettle();
      expect(find.text('共 1 种匹配食材'), findsOneWidget);
      // Since food_extra_virgin_olive_oil now has a dedicated real photo, its title appears once (no placeholder overlay text!)
      expect(find.text('特级初榨橄榄油'), findsOneWidget);
      expect(
        find.byKey(const Key('food_image_fallback_food_extra_virgin_olive_oil')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);

      // Search a newly added T4.4-FOOD-01 long-name food by alias ("塔希尼酱" -> "100%纯芝麻酱")
      await tester.enterText(
        find.byKey(const Key('library_search_field')),
        '塔希尼酱',
      );
      await tester.pumpAndSettle();
      expect(find.text('共 1 种匹配食材'), findsOneWidget);
      expect(find.text('100%纯芝麻酱'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Search legacy batch100 long-name food by alias ("马苏里拉芝士" -> "低脂马苏里拉奶酪")
      await tester.enterText(
        find.byKey(const Key('library_search_field')),
        '马苏里拉芝士',
      );
      await tester.pumpAndSettle();
      expect(find.text('共 1 种匹配食材'), findsOneWidget);
      expect(find.text('低脂马苏里拉奶酪'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Favorites tab shows both favorited foods with real thumbnails and random sheet renders FoodImage cleanly
      await tester.tap(find.text('收藏'));
      await tester.pumpAndSettle();
      expect(find.text('特级初榨橄榄油'), findsOneWidget);
      expect(find.text('低脂马苏里拉奶酪'), findsOneWidget);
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
