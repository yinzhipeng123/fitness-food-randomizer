import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:what_to_eat_today/core/constants/app_constants.dart';
import 'package:what_to_eat_today/domain/entities/category.dart';
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/food_nutrition_state.dart';

bool _isValidWebpBytes(List<int> bytes) {
  if (bytes.length < 12) return false;
  return bytes[0] == 0x52 && // R
      bytes[1] == 0x49 && // I
      bytes[2] == 0x46 && // F
      bytes[3] == 0x46 && // F
      bytes[8] == 0x57 && // W
      bytes[9] == 0x45 && // E
      bytes[10] == 0x42 && // B
      bytes[11] == 0x50; // P
}

void main() {
  group('Verified 300-food seed dataset (assets/data/foods_v1.json) [T4.4-FOOD-01]', () {
    late Map<String, dynamic> decoded;
    late List<FoodCategory> categories;
    late List<Food> foods;

    const List<String> preservedBatch100Ids = <String>[
      // Original Batch 50
      'food_chicken_breast',
      'food_beef_tenderloin',
      'food_egg',
      'food_salmon',
      'food_shrimp',
      'food_cod',
      'food_broccoli',
      'food_spinach',
      'food_shiitake',
      'food_strawberry',
      'food_blueberry',
      'food_raspberry',
      'food_oats',
      'food_sweet_potato',
      'food_brown_rice',
      'food_firm_tofu',
      'food_edamame',
      'food_walnut',
      'food_almond',
      'food_greek_yogurt',
      'food_chicken_thigh',
      'food_pork_tenderloin',
      'food_turkey_breast',
      'food_quail_egg',
      'food_tuna',
      'food_sea_bass',
      'food_scallop',
      'food_asparagus',
      'food_kale',
      'food_tomato',
      'food_cucumber',
      'food_carrot',
      'food_purple_cabbage',
      'food_white_button_mushroom',
      'food_okra',
      'food_avocado',
      'food_banana',
      'food_apple',
      'food_kiwifruit',
      'food_grapefruit',
      'food_quinoa',
      'food_sweet_corn',
      'food_potato',
      'food_chickpea',
      'food_black_bean',
      'food_chia_seed',
      'food_pumpkin_seed',
      'food_lowfat_milk',
      'food_cottage_cheese',
      'food_extra_virgin_olive_oil',
      // Preserved T4.1-FOOD-02 Batch 51..100
      'food_duck_breast',
      'food_beef_sirloin',
      'food_beef_shank',
      'food_lamb_leg_lean',
      'food_duck_egg',
      'food_chicken_liver',
      'food_mackerel',
      'food_sardine',
      'food_rainbow_trout',
      'food_oyster',
      'food_mussel',
      'food_squid',
      'food_cauliflower',
      'food_green_cabbage',
      'food_baby_bok_choy',
      'food_brussels_sprouts',
      'food_celery',
      'food_cherry_tomato',
      'food_zucchini',
      'food_eggplant',
      'food_red_bell_pepper',
      'food_beetroot',
      'food_green_beans',
      'food_blackberry',
      'food_navel_orange',
      'food_lemon',
      'food_peach',
      'food_sweet_cherry',
      'food_mango',
      'food_pineapple',
      'food_pomegranate',
      'food_watermelon',
      'food_buckwheat_groats',
      'food_foxtail_millet',
      'food_pearl_barley',
      'food_taro',
      'food_chestnut',
      'food_yellow_soybean',
      'food_mung_bean',
      'food_red_kidney_bean',
      'food_red_lentil',
      'food_fresh_green_pea',
      'food_cashew',
      'food_pistachio',
      'food_flaxseed',
      'food_whole_milk',
      'food_plain_yogurt',
      'food_mozzarella_part_skim',
      'food_parmesan_cheese',
      'food_pure_cocoa_powder',
    ];

    const Map<String, int> expectedBatch300CategoryCounts = <String, int>{
      'meat_poultry': 39,
      'seafood': 36,
      'vegetable': 66,
      'fruit': 51,
      'grain_tuber': 33,
      'legume': 27,
      'nut_seed': 21,
      'dairy_egg': 27,
    };

    setUpAll(() {
      final File file = File(AppConstants.seedAssetPath);
      expect(file.existsSync(), isTrue);
      decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      categories = (decoded['categories'] as List<dynamic>)
          .map((dynamic e) => FoodCategory.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      foods = (decoded['foods'] as List<dynamic>)
          .map((dynamic e) => Food.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    });

    test('contains 300 unique approved foods (100 preserved + 200 new) with exact 8-category distribution', () {
      expect(decoded['seedVersion'], '4.0.0-batch300');
      expect(decoded['taskId'], 'T4.4-FOOD-01');
      expect(categories.length, 10);
      expect(foods.length, 300);
      expect(preservedBatch100Ids.length, 100);

      final Set<String> primaryCategoryIds = categories
          .where((FoodCategory c) => c.kind == CategoryKind.primary)
          .map((FoodCategory c) => c.id)
          .toSet();

      final Set<String> seenIds = <String>{};
      final Set<String> seenNamesZh = <String>{};
      final Set<String> seenNamesEn = <String>{};
      final Map<String, int> categoryCounts = <String, int>{};

      for (final Food food in foods) {
        expect(seenIds.add(food.id), isTrue, reason: 'Duplicate ID: ${food.id}');
        expect(
          seenNamesZh.add(food.nameZh),
          isTrue,
          reason: 'Duplicate Chinese name: ${food.nameZh}',
        );
        expect(
          seenNamesEn.add(food.nameEn.toLowerCase()),
          isTrue,
          reason: 'Duplicate English name: ${food.nameEn}',
        );
        expect(food.isApproved, isTrue);
        expect(primaryCategoryIds, contains(food.primaryCategoryId));
        categoryCounts[food.primaryCategoryId] =
            (categoryCounts[food.primaryCategoryId] ?? 0) + 1;

        expect(food.oneLineBenefit.trim(), isNotEmpty);
        expect(food.whyRecommended.trim(), isNotEmpty);
        expect(food.bodyBenefits.trim(), isNotEmpty);
        expect(food.fitnessValue.trim(), isNotEmpty);
        expect(food.eatingSuggestions.trim(), isNotEmpty);
        expect(food.precautions.trim(), isNotEmpty);
        expect(food.ediblePart.trim(), isNotEmpty);
        expect(food.aliases, isNotEmpty, reason: '${food.id} missing aliases');

        expect(food.states, isNotEmpty);
        expect(
          food.states.any(
            (FoodNutritionState s) => s.stateCode == food.defaultStateCode,
          ),
          isTrue,
          reason: '${food.id} missing default state ${food.defaultStateCode}',
        );
      }

      expect(categoryCounts, expectedBatch300CategoryCounts);
      for (final String priorId in preservedBatch100Ids) {
        expect(
          seenIds,
          contains(priorId),
          reason: 'Existing food ID must be preserved for upgrade compatibility: $priorId',
        );
      }
      final Set<String> newlyAddedIds = seenIds.difference(preservedBatch100Ids.toSet());
      expect(newlyAddedIds.length, 200);
    });

    test('verifies scientific numeric bounds, corrected shrimp/beef USDA citations, and zero prohibited claims', () {
      final Map<String, Food> byId = <String, Food>{
        for (final Food f in foods) f.id: f,
      };

      // Explicit audit fixes required by T4.1-FOOD-02:
      final Food shrimp = byId['food_shrimp']!;
      expect(shrimp.dataSource, contains('#175179'));
      expect(shrimp.dataSource, contains('#175180'));
      expect(shrimp.dataSource, isNot(contains('#175181')));
      expect(shrimp.stateByCode('raw').energyKcal, 85.0);
      expect(shrimp.stateByCode('raw').proteinG, 20.1);
      expect(shrimp.stateByCode('raw').fiberG, isNull);
      expect(shrimp.stateByCode('cooked').energyKcal, 99.0);
      expect(shrimp.stateByCode('cooked').proteinG, 24.0);

      final Food beefTenderloin = byId['food_beef_tenderloin']!;
      expect(beefTenderloin.dataSource, contains('#171767'));
      expect(beefTenderloin.dataSource, contains('#170641'));
      expect(beefTenderloin.dataSource, isNot(contains('#170208')));
      expect(beefTenderloin.dataSource, isNot(contains('#170209')));
      expect(beefTenderloin.stateByCode('raw').energyKcal, 139.0);
      expect(beefTenderloin.stateByCode('raw').proteinG, 21.9);
      expect(beefTenderloin.stateByCode('cooked').energyKcal, 198.0);
      expect(beefTenderloin.stateByCode('cooked').proteinG, 30.7);

      final Food broccoli = byId['food_broccoli']!;
      expect(broccoli.dataSource, contains('#170379'));
      expect(broccoli.dataSource, contains('#169967'));
      expect(broccoli.dataSource, isNot(contains('#170380')));

      for (final Food food in foods) {
        expect(food.dataSource.trim(), isNotEmpty);
        expect(food.dataSource, contains('USDA FoodData Central'));
        expect(food.dataVersion.trim(), isNotEmpty);
        expect(food.lastVerifiedDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
        expect(food.imageLicense.trim(), isNotEmpty);

        final String allCopy = <String>[
          food.oneLineBenefit,
          food.whyRecommended,
          food.bodyBenefits,
          food.fitnessValue,
          food.eatingSuggestions,
          food.precautions,
        ].join(' ');

        for (final String banned in AppConstants.prohibitedHealthClaims) {
          expect(
            allCopy.contains(banned),
            isFalse,
            reason: '${food.id} contains prohibited claim: $banned',
          );
        }

        for (final FoodNutritionState st in food.states) {
          expect(st.stateLabel.trim(), isNotEmpty);
          expect(st.weightBasisLabel.trim(), isNotEmpty);
          expect(st.yieldFromBase, greaterThan(0));
          expect(st.typicalServingMinG, greaterThan(0));
          expect(
            st.typicalServingMaxG,
            greaterThanOrEqualTo(st.typicalServingMinG),
          );
          if (st.energyKcal != null) {
            expect(st.energyKcal!, inInclusiveRange(0, 950));
          }
          if (st.proteinG != null) {
            expect(st.proteinG!, inInclusiveRange(0, 100));
          }
          if (st.fatG != null) {
            expect(st.fatG!, inInclusiveRange(0, 100));
          }
          if (st.carbsG != null) {
            expect(st.carbsG!, inInclusiveRange(0, 100));
          }
          if (st.fiberG != null) {
            expect(st.fiberG!, inInclusiveRange(0, 100));
          }
        }
      }
    });

    test('verifies 300/300 real WebP photos exist, map 1-to-1 to food IDs, and carry complete commercial licenses', () {
      final File placeholderFile = File(AppConstants.placeholderImagePath);
      expect(placeholderFile.existsSync(), isTrue);
      expect(_isValidWebpBytes(placeholderFile.readAsBytesSync()), isTrue);

      const List<String> forbiddenLicenseTokens = <String>[
        'CC BY-NC',
        'CC BY-ND',
        'CC BY-SA',
        'NC-SA',
        'NC-ND',
        'GFDL',
        'All rights reserved',
      ];

      final Set<String> referencedDedicatedPaths = <String>{};
      final Set<String> seenSourceUrls = <String>{};
      int dedicatedCount = 0;

      for (final Food food in foods) {
        expect(food.imageAsset, food.imagePath);
        expect(
          food.hasDedicatedPhoto,
          isTrue,
          reason: 'All 300 foods must have dedicated real photography: ${food.id}',
        );
        expect(food.imageAsset, 'assets/images/foods/${food.id}.webp');
        expect(
          referencedDedicatedPaths.add(food.imageAsset),
          isTrue,
          reason: 'Image asset duplicated across foods: ${food.imageAsset}',
        );

        final File assetFile = File(food.imageAsset);
        expect(
          assetFile.existsSync(),
          isTrue,
          reason: 'Missing WebP asset for ${food.id}: ${food.imageAsset}',
        );
        final List<int> bytes = assetFile.readAsBytesSync();
        expect(
          bytes.length,
          greaterThan(1000),
          reason: 'WebP asset suspiciously small: ${food.imageAsset}',
        );
        expect(
          _isValidWebpBytes(bytes),
          isTrue,
          reason: 'Asset is not a valid WebP file: ${food.imageAsset}',
        );

        final String license = food.imageLicense;
        expect(
          license.contains('CC0') ||
              license.contains('Public domain') ||
              license.contains('Public Domain') ||
              license.contains('CC BY'),
          isTrue,
          reason: 'Photo must carry CC0 / Public domain / CC BY license: ${food.id} -> $license',
        );
        expect(
          license.contains('许可链接：http://') || license.contains('许可链接：https://'),
          isTrue,
          reason: 'Photo must include license URL: ${food.id} -> $license',
        );
        expect(
          license.contains('作者：'),
          isTrue,
          reason: 'Photo must include author attribution: ${food.id}',
        );
        expect(
          license.contains('来源：'),
          isTrue,
          reason: 'Photo must include source attribution: ${food.id}',
        );

        final Iterable<RegExpMatch> urls = RegExp(r'https?://\S+').allMatches(license);
        expect(
          urls.length,
          greaterThanOrEqualTo(2),
          reason: 'Photo license must include both license URL and source page URL: ${food.id}',
        );
        final String sourceUrl = urls.last.group(0)!;
        expect(
          seenSourceUrls.add(sourceUrl),
          isTrue,
          reason: 'Duplicate source image URL across different foods: ${food.id} -> $sourceUrl',
        );

        for (final String forbidden in forbiddenLicenseTokens) {
          expect(
            license.toUpperCase().contains(forbidden.toUpperCase()),
            isFalse,
            reason: '${food.id} license contains forbidden token "$forbidden": $license',
          );
        }

        dedicatedCount++;
      }

      expect(dedicatedCount, 300);

      // Ensure zero orphaned or unreferenced files in assets/images/foods/.
      final Directory foodsImageDir = Directory('assets/images/foods');
      expect(foodsImageDir.existsSync(), isTrue);
      final List<String> diskFiles = foodsImageDir
          .listSync()
          .whereType<File>()
          .map((File f) => f.path.replaceAll('\\', '/'))
          .toList(growable: false);
      expect(diskFiles.length, 300);
      expect(diskFiles.toSet(), referencedDedicatedPaths);

      // Verify docs/DATA_SOURCES.md registers all 300 food IDs and WebP paths.
      final File dataSourcesDoc = File('docs/DATA_SOURCES.md');
      expect(dataSourcesDoc.existsSync(), isTrue);
      final String docText = dataSourcesDoc.readAsStringSync();
      for (final Food food in foods) {
        expect(
          docText,
          contains(food.id),
          reason: 'docs/DATA_SOURCES.md missing food ID ${food.id}',
        );
        expect(
          docText,
          contains(food.imageAsset),
          reason: 'docs/DATA_SOURCES.md missing image path ${food.imageAsset}',
        );
      }
    });
  });

  group('500-food master catalog alignment (docs/catalog/food_catalog_500.json) [T4.4-FOOD-01]', () {
    late Map<String, dynamic> catalog;
    late List<Map<String, dynamic>> items;
    late Set<String> activeSeedIds;

    const Map<String, int> target500Quotas = <String, int>{
      'meat_poultry': 65,
      'seafood': 60,
      'vegetable': 110,
      'fruit': 85,
      'grain_tuber': 55,
      'legume': 45,
      'nut_seed': 35,
      'dairy_egg': 45,
    };

    const List<String> forbiddenRecipeTerms = <String>[
      '炒饭',
      '盖饭',
      '沙拉',
      '汉堡',
      '披萨',
      '三明治',
      '便当',
      '套餐',
      '火锅',
      '拉面',
      '麻辣烫',
      '汤面',
      '焖饭',
      '炒面',
    ];

    setUpAll(() {
      final File catalogFile = File('docs/catalog/food_catalog_500.json');
      expect(catalogFile.existsSync(), isTrue);
      catalog = jsonDecode(catalogFile.readAsStringSync()) as Map<String, dynamic>;
      items = (catalog['items'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .toList(growable: false);

      final Map<String, dynamic> seed =
          jsonDecode(File(AppConstants.seedAssetPath).readAsStringSync())
              as Map<String, dynamic>;
      activeSeedIds = (seed['foods'] as List<dynamic>)
          .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
          .toSet();
    });

    test('retains 500 unique single foods with exact quotas and zero recipes', () {
      expect(catalog['taskId'], 'T4.4-FOOD-01');
      expect(catalog['totalTargetCount'], 500);
      expect(catalog['verifiedActiveCount'], 300);
      expect(catalog['pendingVerificationCount'], 200);
      expect(items.length, 500);

      final Set<String> seenIds = <String>{};
      final Set<String> seenZh = <String>{};
      final Set<String> seenEn = <String>{};
      final Map<String, int> categoryCounts = <String, int>{};

      for (final Map<String, dynamic> item in items) {
        final String id = item['id'] as String;
        final String nameZh = item['nameZh'] as String;
        final String nameEn = item['nameEn'] as String;
        final String cat = item['primaryCategoryId'] as String;
        final String processingType = item['processingType'] as String;

        expect(id, startsWith('food_'));
        expect(seenIds.add(id), isTrue, reason: 'Duplicate catalog ID: $id');
        expect(seenZh.add(nameZh), isTrue, reason: 'Duplicate catalog nameZh: $nameZh');
        expect(
          seenEn.add(nameEn.toLowerCase()),
          isTrue,
          reason: 'Duplicate catalog nameEn: $nameEn',
        );
        expect(
          <String>{
            'single_whole_ingredient',
            'minimally_processed_single_food',
          },
          contains(processingType),
          reason: '$id has invalid processingType: $processingType',
        );
        for (final String recipeTerm in forbiddenRecipeTerms) {
          expect(
            nameZh.contains(recipeTerm),
            isFalse,
            reason: 'Catalog item must be single food, not recipe: $nameZh',
          );
        }

        categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
      }

      expect(categoryCounts, target500Quotas);
    });

    test('aligns 300 verified items 1-to-1 with active seed and keeps 200 pending items unimported & non-fabricated', () {
      final List<Map<String, dynamic>> verifiedItems = items
          .where((Map<String, dynamic> e) => e['verificationStatus'] == 'verified')
          .toList(growable: false);
      final List<Map<String, dynamic>> pendingItems = items
          .where(
            (Map<String, dynamic> e) =>
                e['verificationStatus'] == 'pending_verification',
          )
          .toList(growable: false);

      expect(verifiedItems.length, 300);
      expect(pendingItems.length, 200);
      expect(
        verifiedItems.map((Map<String, dynamic> e) => e['id'] as String).toSet(),
        activeSeedIds,
      );

      final int verifiedPhotos = verifiedItems
          .where((Map<String, dynamic> e) => e['imageStatus'] == 'verified_photo')
          .length;
      expect(verifiedPhotos, 300);

      for (final Map<String, dynamic> pending in pendingItems) {
        expect(pending['imageStatus'], 'pending');
        expect(pending.containsKey('states'), isFalse);
        expect(pending.containsKey('energyKcal'), isFalse);
        expect(pending.containsKey('proteinG'), isFalse);
        expect(pending.containsKey('fatG'), isFalse);
        expect(pending.containsKey('carbsG'), isFalse);
      }
    });
  });
}
