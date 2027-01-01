import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:what_to_eat_today/core/constants/app_constants.dart';
import 'package:what_to_eat_today/data/database/app_database.dart';
import 'package:what_to_eat_today/data/database/database_seeder.dart';
import 'package:what_to_eat_today/data/repositories/shared_prefs_user_preferences_repository.dart';
import 'package:what_to_eat_today/data/repositories/sqlite_food_repository.dart';
import 'package:what_to_eat_today/data/repositories/sqlite_user_data_repository.dart';
import 'package:what_to_eat_today/domain/entities/category.dart';
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/random_history_entry.dart';
import 'package:what_to_eat_today/domain/entities/user_profile.dart';
import 'package:what_to_eat_today/domain/services/food_randomizer.dart';
import 'package:what_to_eat_today/domain/services/nutrition_calculator.dart';
import 'package:what_to_eat_today/presentation/controllers/app_controller.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SQLite persistence, search, category random, 100->300 upgrade & history preservation [T4.4-FOOD-01]', () {
    late AppDatabase appDatabase;
    late SqliteFoodRepository foodRepo;
    late SqliteUserDataRepository userDataRepo;
    late String seedJson;

    setUp(() async {
      seedJson = File(AppConstants.seedAssetPath).readAsStringSync();
      appDatabase = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      );
      await DatabaseSeeder(appDatabase).ensureSeeded(jsonOverride: seedJson);
      foodRepo = SqliteFoodRepository(appDatabase);
      userDataRepo = SqliteUserDataRepository(appDatabase);
    });

    tearDown(() async {
      await appDatabase.close();
    });

    test('seeds 300 approved foods and database-driven categories idempotently', () async {
      final List<FoodCategory> categories = await foodRepo.getCategories();
      final List<Food> foods = await foodRepo.getApprovedFoods();
      expect(categories.length, 10);
      expect(foods.length, 300);

      // Re-seeding does not wipe user favorites or duplicate rows.
      await userDataRepo.addFavorite('food_chicken_breast');
      await userDataRepo.addFavorite('food_mackerel');
      await userDataRepo.addFavorite('food_tempeh');
      await DatabaseSeeder(appDatabase).ensureSeeded(jsonOverride: seedJson);
      expect((await foodRepo.getApprovedFoods()).length, 300);
      expect(
        await userDataRepo.getFavoriteFoodIds(),
        containsAll(<String>['food_chicken_breast', 'food_mackerel', 'food_tempeh']),
      );
    });

    test('supports Chinese name, alias, and English search across all 300 foods (legacy 100 + new 200)', () async {
      expect(
        (await foodRepo.searchApprovedFoods(query: '西兰花')).map((Food f) => f.id),
        <String>['food_broccoli'],
      );
      // Existing 50 aliases
      expect(
        (await foodRepo.searchApprovedFoods(query: '鸡脯肉')).map((Food f) => f.id),
        <String>['food_chicken_breast'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '地瓜')).map((Food f) => f.id),
        <String>['food_sweet_potato'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '覆盆子')).map((Food f) => f.id),
        <String>['food_raspberry'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '西红柿')).map((Food f) => f.id),
        <String>['food_tomato'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '鳄梨')).map((Food f) => f.id),
        containsAll(<String>['food_avocado', 'food_avocado_oil']),
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: 'EVOO')).map((Food f) => f.id),
        <String>['food_extra_virgin_olive_oil'],
      );

      // Newly added 50 aliases & English names
      expect(
        (await foodRepo.searchApprovedFoods(query: '青花鱼')).map((Food f) => f.id),
        <String>['food_mackerel'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '车厘子')).map((Food f) => f.id),
        <String>['food_sweet_cherry'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '小油菜')).map((Food f) => f.id),
        <String>['food_baby_bok_choy'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '角瓜')).map((Food f) => f.id),
        containsAll(<String>['food_zucchini', 'food_horned_melon']),
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '红菜头')).map((Food f) => f.id),
        <String>['food_beetroot'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '胡麻籽')).map((Food f) => f.id),
        <String>['food_flaxseed'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '帕玛森芝士')).map((Food f) => f.id),
        <String>['food_parmesan_cheese'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '小扁豆')).map((Food f) => f.id),
        <String>['food_red_lentil'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: 'buckwheat')).map((Food f) => f.id),
        containsAll(<String>['food_buckwheat_groats', 'food_buckwheat_flour']),
      );

      // Newly added T4.4-FOOD-01 200-food aliases & English names
      expect(
        (await foodRepo.searchApprovedFoods(query: '牛小米龙')).map((Food f) => f.id),
        <String>['food_beef_round'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '芭乐')).map((Food f) => f.id),
        <String>['food_guava'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '沙葛')).map((Food f) => f.id),
        <String>['food_jicama'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '塔希尼酱')).map((Food f) => f.id),
        <String>['food_pure_tahini'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '埃曼塔尔奶酪')).map((Food f) => f.id),
        <String>['food_swiss_cheese'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: 'tempeh')).map((Food f) => f.id),
        <String>['food_tempeh'],
      );

      final List<FoodCategory> cats = await foodRepo.getCategories();
      final FoodCategory highProtein = cats.firstWhere(
        (FoodCategory c) => c.id == 'high_protein',
      );
      final List<Food> highProteinFoods = await foodRepo.searchApprovedFoods(
        category: highProtein,
      );
      expect(highProteinFoods.length, greaterThanOrEqualTo(90));
      expect(
        highProteinFoods.every((Food f) => f.nutritionTags.contains('high_protein')),
        isTrue,
      );
    });

    test('supports all-food random and category random across all 8 primary categories and high_protein tag filter for 300 foods', () async {
      final List<FoodCategory> randomCats = await foodRepo.getCategories(
        forRandomBar: true,
      );
      final List<Food> allFoods = await foodRepo.getApprovedFoods();
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(20261231));
      const UserProfile profile = UserProfile();

      // Verify all-food random (category == null) works across 300 foods without consecutive repeats
      String? prevAllId;
      final List<RandomHistoryEntry> allHistory = <RandomHistoryEntry>[];
      for (int i = 0; i < 15; i++) {
        final RandomDrawResult res = randomizer.draw(
          allFoods: allFoods,
          profile: profile,
          category: null,
          recentHistory: allHistory,
          currentDisplayedFoodId: prevAllId,
        );
        expect(res.food, isNotNull);
        if (prevAllId != null) {
          expect(res.food!.id, isNot(prevAllId));
        }
        prevAllId = res.food!.id;
        allHistory.insert(
          0,
          RandomHistoryEntry(
            foodId: res.food!.id,
            categoryFilterId: null,
            drawnAt: DateTime(2026, 12, 31, 9, i),
          ),
        );
      }

      // 8 primary categories + 1 high_protein tag filter = 9 random bar categories
      expect(randomCats.length, 9);

      for (final FoodCategory category in randomCats) {
        String? previousId;
        final List<RandomHistoryEntry> history = <RandomHistoryEntry>[];
        for (int i = 0; i < 8; i++) {
          final RandomDrawResult drawResult = randomizer.draw(
            allFoods: allFoods,
            profile: profile,
            category: category,
            recentHistory: history,
            currentDisplayedFoodId: previousId,
          );
          final Food? picked = drawResult.food;
          expect(picked, isNotNull, reason: 'Category ${category.id} returned null');
          expect(
            category.matchesFood(picked!),
            isTrue,
            reason: 'Picked ${picked.id} does not match category ${category.id}',
          );
          if (previousId != null) {
            expect(
              picked.id,
              isNot(previousId),
              reason: 'Consecutive duplicate in category ${category.id}',
            );
          }
          previousId = picked.id;
          history.insert(
            0,
            RandomHistoryEntry(
              foodId: picked.id,
              categoryFilterId: category.id,
              drawnAt: DateTime(2026, 12, 28, 10, i),
            ),
          );
        }
      }
    });

    test('preserves all favorites, history entries, and exact timestamps when upgrading from 2.0.0-batch50 to 4.0.0-batch300', () async {
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'what_to_eat_upgrade_50_to_100_',
      );
      final String dbPath = '${tempDir.path}${Platform.pathSeparator}upgrade_100.db';
      final AppDatabase upgradeDb = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: dbPath,
      );
      addTearDown(() async {
        await upgradeDb.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      // Build simulated 2.0.0-batch50 payload (first 50 foods, simulating old placeholder paths for food_cottage_cheese & food_avocado).
      final Map<String, dynamic> fullSeed =
          jsonDecode(seedJson) as Map<String, dynamic>;
      final List<dynamic> first50 = (fullSeed['foods'] as List<dynamic>)
          .take(50)
          .map((dynamic item) {
            final Map<String, dynamic> copy = Map<String, dynamic>.from(
              item as Map<String, dynamic>,
            );
            if (copy['id'] == 'food_cottage_cheese' || copy['id'] == 'food_avocado') {
              copy['imagePath'] = AppConstants.placeholderImagePath;
              copy['imageAsset'] = AppConstants.placeholderImagePath;
            }
            return copy;
          })
          .toList(growable: false);
      final String legacy50Seed = jsonEncode(<String, dynamic>{
        'seedVersion': '2.0.0-batch50',
        'categories': fullSeed['categories'],
        'foods': first50,
      });

      final DatabaseSeeder seeder = DatabaseSeeder(upgradeDb);
      final SqliteFoodRepository upgradeFoodRepo = SqliteFoodRepository(upgradeDb);
      final SqliteUserDataRepository upgradeUserRepo =
          SqliteUserDataRepository(upgradeDb);

      await seeder.ensureSeeded(jsonOverride: legacy50Seed);
      expect((await upgradeFoodRepo.getApprovedFoods()).length, 50);

      // Persist user favorites and random history with explicit fixed timestamps on v2 (50 foods).
      const List<String> savedFavIds = <String>[
        'food_chicken_breast',
        'food_beef_tenderloin',
        'food_shrimp',
        'food_avocado',
        'food_cottage_cheese',
      ];
      for (final String fid in savedFavIds) {
        await upgradeUserRepo.addFavorite(fid);
      }

      final Database rawDb = await upgradeDb.database;
      const int ts1 = 1798300001000;
      const int ts2 = 1798300062000;
      const int ts3 = 1798300123000;
      await rawDb.insert('random_history', <String, Object?>{
        'food_id': 'food_shrimp',
        'category_filter_id': 'seafood',
        'drawn_at': ts1,
      });
      await rawDb.insert('random_history', <String, Object?>{
        'food_id': 'food_beef_tenderloin',
        'category_filter_id': 'meat_poultry',
        'drawn_at': ts2,
      });
      await rawDb.insert('random_history', <String, Object?>{
        'food_id': 'food_cottage_cheese',
        'category_filter_id': null,
        'drawn_at': ts3,
      });

      // Upgrade in-place from 2.0.0-batch50 to 4.0.0-batch300.
      await seeder.ensureSeeded(jsonOverride: seedJson);

      final List<Food> upgradedFoods = await upgradeFoodRepo.getApprovedFoods();
      expect(upgradedFoods.length, 300);

      // All 5 pre-existing favorites must survive untouched.
      expect(await upgradeUserRepo.getFavoriteFoodIds(), savedFavIds.toSet());

      // All 3 pre-existing random history rows must retain exact foodId, filter, and drawnAt timestamps!
      final List<RandomHistoryEntry> history = await upgradeUserRepo
          .getRecentHistory(limit: 10);
      expect(history.length, 3);
      expect(history[0].foodId, 'food_cottage_cheese');
      expect(history[0].categoryFilterId, isNull);
      expect(history[0].drawnAt.millisecondsSinceEpoch, ts3);
      expect(history[1].foodId, 'food_beef_tenderloin');
      expect(history[1].categoryFilterId, 'meat_poultry');
      expect(history[1].drawnAt.millisecondsSinceEpoch, ts2);
      expect(history[2].foodId, 'food_shrimp');
      expect(history[2].categoryFilterId, 'seafood');
      expect(history[2].drawnAt.millisecondsSinceEpoch, ts1);

      // Existing foods gained their new real photos and updated USDA citations.
      final Food? upgradedCottage = await upgradeFoodRepo.getFoodById(
        'food_cottage_cheese',
      );
      expect(upgradedCottage, isNotNull);
      expect(
        upgradedCottage!.imageAsset,
        'assets/images/foods/food_cottage_cheese.webp',
      );

      final Food? upgradedShrimp = await upgradeFoodRepo.getFoodById('food_shrimp');
      expect(upgradedShrimp, isNotNull);
      expect(upgradedShrimp!.dataSource, contains('#175179'));

      // Newly added foods (51..100) support favoriting and history recording cleanly.
      await upgradeUserRepo.addFavorite('food_duck_breast');
      await upgradeUserRepo.recordRandomDraw(
        foodId: 'food_blackberry',
        categoryFilterId: 'fruit',
      );
      expect(
        await upgradeUserRepo.getFavoriteFoodIds(),
        containsAll(<String>[...savedFavIds, 'food_duck_breast']),
      );
      final List<RandomHistoryEntry> updatedHistory = await upgradeUserRepo
          .getRecentHistory(limit: 10);
      expect(updatedHistory.length, 4);
      expect(updatedHistory.first.foodId, 'food_blackberry');
    });

    test('preserves all favorites, history entries, and exact timestamps when upgrading from 3.0.0-batch100 to 4.0.0-batch300 [T4.4-FOOD-01]', () async {
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'what_to_eat_upgrade_100_to_300_',
      );
      final String dbPath = '${tempDir.path}${Platform.pathSeparator}upgrade_300.db';
      final AppDatabase upgradeDb = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: dbPath,
      );
      addTearDown(() async {
        await upgradeDb.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final Map<String, dynamic> fullSeed =
          jsonDecode(seedJson) as Map<String, dynamic>;
      final List<dynamic> first100 = (fullSeed['foods'] as List<dynamic>)
          .take(100)
          .toList(growable: false);
      final String legacy100Seed = jsonEncode(<String, dynamic>{
        'seedVersion': '3.0.0-batch100',
        'taskId': 'T4.1-FOOD-02',
        'categories': fullSeed['categories'],
        'foods': first100,
      });

      final DatabaseSeeder seeder = DatabaseSeeder(upgradeDb);
      final SqliteFoodRepository upgradeFoodRepo = SqliteFoodRepository(upgradeDb);
      final SqliteUserDataRepository upgradeUserRepo =
          SqliteUserDataRepository(upgradeDb);

      await seeder.ensureSeeded(jsonOverride: legacy100Seed);
      expect((await upgradeFoodRepo.getApprovedFoods()).length, 100);

      // Persist favorites & fixed-timestamp history spanning batch50 and batch100 foods.
      const List<String> savedFavIds = <String>[
        'food_chicken_breast',
        'food_shrimp',
        'food_mackerel',
        'food_cauliflower',
        'food_parmesan_cheese',
      ];
      for (final String fid in savedFavIds) {
        await upgradeUserRepo.addFavorite(fid);
      }

      final Database rawDb = await upgradeDb.database;
      const int ts1 = 1798500001000;
      const int ts2 = 1798500062000;
      const int ts3 = 1798500123000;
      await rawDb.insert('random_history', <String, Object?>{
        'food_id': 'food_mackerel',
        'category_filter_id': 'seafood',
        'drawn_at': ts1,
      });
      await rawDb.insert('random_history', <String, Object?>{
        'food_id': 'food_cauliflower',
        'category_filter_id': 'vegetable',
        'drawn_at': ts2,
      });
      await rawDb.insert('random_history', <String, Object?>{
        'food_id': 'food_parmesan_cheese',
        'category_filter_id': null,
        'drawn_at': ts3,
      });

      // Upgrade in-place to 4.0.0-batch300 without dropping DB or cascading deletes.
      await seeder.ensureSeeded(jsonOverride: seedJson);
      expect((await upgradeFoodRepo.getApprovedFoods()).length, 300);

      // All 5 pre-existing favorites survive untouched.
      expect(await upgradeUserRepo.getFavoriteFoodIds(), savedFavIds.toSet());

      // All 3 pre-existing random history rows retain exact foodId, filter, and timestamps.
      final List<RandomHistoryEntry> history = await upgradeUserRepo
          .getRecentHistory(limit: 10);
      expect(history.length, 3);
      expect(history[0].foodId, 'food_parmesan_cheese');
      expect(history[0].drawnAt.millisecondsSinceEpoch, ts3);
      expect(history[1].foodId, 'food_cauliflower');
      expect(history[1].drawnAt.millisecondsSinceEpoch, ts2);
      expect(history[2].foodId, 'food_mackerel');
      expect(history[2].drawnAt.millisecondsSinceEpoch, ts1);

      // Newly added foods (101..300) support favoriting & random history recording cleanly.
      await upgradeUserRepo.addFavorite('food_pork_ribs');
      await upgradeUserRepo.addFavorite('food_guava');
      await upgradeUserRepo.recordRandomDraw(
        foodId: 'food_tempeh',
        categoryFilterId: 'legume',
      );
      expect(
        await upgradeUserRepo.getFavoriteFoodIds(),
        containsAll(<String>[...savedFavIds, 'food_pork_ribs', 'food_guava']),
      );
      final List<RandomHistoryEntry> updatedHistory = await upgradeUserRepo
          .getRecentHistory(limit: 10);
      expect(updatedHistory.length, 4);
      expect(updatedHistory.first.foodId, 'food_tempeh');
    });

    test('persists favorites and caps random history at 20 entries', () async {
      await userDataRepo.addFavorite('food_chicken_breast');
      await userDataRepo.addFavorite('food_blueberry');
      expect(
        await userDataRepo.getFavoriteFoodIds(),
        <String>{'food_chicken_breast', 'food_blueberry'},
      );

      await userDataRepo.removeFavorite('food_chicken_breast');
      expect(await userDataRepo.getFavoriteFoodIds(), <String>{'food_blueberry'});

      final List<Food> foods = await foodRepo.getApprovedFoods();
      for (int i = 0; i < 25; i++) {
        await userDataRepo.recordRandomDraw(
          foodId: foods[i % foods.length].id,
          categoryFilterId: null,
        );
      }

      final List<RandomHistoryEntry> history = await userDataRepo.getRecentHistory(
        limit: 50,
      );
      expect(history.length, AppConstants.maxRandomHistoryLength);
    });

    test('restores profile, favorites, and history after simulated app restart and clears cleanly', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SharedPrefsUserPreferencesRepository prefRepo =
          SharedPrefsUserPreferencesRepository(prefs);

      final AppController firstRun = AppController(
        foodRepository: foodRepo,
        userDataRepository: userDataRepo,
        preferencesRepository: prefRepo,
        nutritionCalculator: const NutritionCalculator(),
        foodRandomizer: FoodRandomizer(),
      );
      await firstRun.initialize();
      await firstRun.completeOnboarding(
        const UserProfile(
          weightKg: 76.5,
          heightCm: 180,
          age: 31,
          fitnessGoal: FitnessGoal.fatLoss,
          weeklyWorkouts: 5,
          mealsPerDay: 4,
          allergens: <String>['shellfish'],
          excludedFoodIds: <String>['food_oats'],
          themePreference: AppThemePreference.dark,
        ),
      );
      await firstRun.toggleFavorite('food_salmon');
      await firstRun.toggleFavorite('food_cauliflower');
      await firstRun.drawRandomFood();

      // Simulate restart with fresh AppController against same local DB & SharedPreferences.
      final AppController secondRun = AppController(
        foodRepository: foodRepo,
        userDataRepository: userDataRepo,
        preferencesRepository: prefRepo,
        nutritionCalculator: const NutritionCalculator(),
        foodRandomizer: FoodRandomizer(),
      );
      await secondRun.initialize();

      expect(secondRun.profile.hasCompletedOnboarding, isTrue);
      expect(secondRun.profile.weightKg, 76.5);
      expect(secondRun.profile.fitnessGoal, FitnessGoal.fatLoss);
      expect(secondRun.profile.allergens, <String>['shellfish']);
      expect(secondRun.profile.excludedFoodIds, <String>['food_oats']);
      expect(secondRun.profile.themePreference, AppThemePreference.dark);
      expect(secondRun.favoriteIds, containsAll(<String>['food_salmon', 'food_cauliflower']));
      expect(secondRun.recentHistory, isNotEmpty);

      // Clear local user data must reset personal data while keeping 300-food catalog intact.
      await secondRun.clearAllLocalData();
      expect(secondRun.favoriteIds, isEmpty);
      expect(secondRun.recentHistory, isEmpty);
      expect(secondRun.profile.allergens, isEmpty);
      expect(secondRun.approvedFoods.length, 300);
    });

    test('preserves legacy user profile, favorites, and history when upgrading to T4.2-NUTRITION-01 profile fields', () async {
      // Simulate a pre-T4.2 saved profile JSON that lacks sex / isPregnantOrLactating / hasMedicalDietaryRestriction
      final String legacyProfileJson = jsonEncode(<String, dynamic>{
        'weightKg': 72.5,
        'heightCm': 176.0,
        'age': 28,
        'fitnessGoal': 'muscle_gain',
        'weeklyWorkouts': 4,
        'activityLevel': 'moderate',
        'mealsPerDay': 4,
        'isSpecialPopulation': false,
        'allergens': <String>['peanut'],
        'dislikedFoodIds': <String>['food_celery'],
        'excludedFoodIds': <String>['food_oyster'],
        'hasCompletedOnboarding': true,
        'themePreference': 'light',
      });
      SharedPreferences.setMockInitialValues(<String, Object>{
        SharedPrefsUserPreferencesRepository.profileKey: legacyProfileJson,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SharedPrefsUserPreferencesRepository prefRepo =
          SharedPrefsUserPreferencesRepository(prefs);

      await userDataRepo.addFavorite('food_pork_tenderloin');
      await userDataRepo.recordRandomDraw(
        foodId: 'food_pork_tenderloin',
        categoryFilterId: 'meat_poultry',
      );

      final AppController controller = AppController(
        foodRepository: foodRepo,
        userDataRepository: userDataRepo,
        preferencesRepository: prefRepo,
        nutritionCalculator: const NutritionCalculator(),
        foodRandomizer: FoodRandomizer(),
      );
      await controller.initialize();

      // Legacy profile loads cleanly without losing any prior preferences, defaulting sex to unspecified
      expect(controller.profile.weightKg, 72.5);
      expect(controller.profile.heightCm, 176.0);
      expect(controller.profile.age, 28);
      expect(controller.profile.sex, BiologicalSex.unspecified);
      expect(controller.profile.fitnessGoal, FitnessGoal.muscleGain);
      expect(controller.profile.allergens, <String>['peanut']);
      expect(controller.profile.excludedFoodIds, <String>['food_oyster']);
      expect(controller.favoriteIds, contains('food_pork_tenderloin'));
      expect(controller.recentHistory.first.foodId, 'food_pork_tenderloin');

      // Updating sex and switching fitnessGoal persists cleanly and keeps favorites/history intact
      await controller.updateProfile(
        controller.profile.copyWith(
          sex: BiologicalSex.male,
          fitnessGoal: FitnessGoal.fatLoss,
        ),
      );
      final UserProfile reloaded = await prefRepo.loadProfile();
      expect(reloaded.sex, BiologicalSex.male);
      expect(reloaded.fitnessGoal, FitnessGoal.fatLoss);
      expect(reloaded.allergens, <String>['peanut']);
      expect(await userDataRepo.getFavoriteFoodIds(), contains('food_pork_tenderloin'));
      expect((await userDataRepo.getRecentHistory()).first.foodId, 'food_pork_tenderloin');
    });
  });
}
