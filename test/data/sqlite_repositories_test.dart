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

  group('SQLite persistence, search, category random, favorites compatibility & restart [T4.1-FOOD-01]', () {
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

    test('seeds 50 approved foods and database-driven categories idempotently', () async {
      final List<FoodCategory> categories = await foodRepo.getCategories();
      final List<Food> foods = await foodRepo.getApprovedFoods();
      expect(categories.length, 10);
      expect(foods.length, 50);

      // Re-seeding does not wipe user favorites or duplicate rows.
      await userDataRepo.addFavorite('food_chicken_breast');
      await DatabaseSeeder(appDatabase).ensureSeeded(jsonOverride: seedJson);
      expect((await foodRepo.getApprovedFoods()).length, 50);
      expect(
        await userDataRepo.getFavoriteFoodIds(),
        contains('food_chicken_breast'),
      );
    });

    test('supports Chinese name, alias, and English search across legacy and new Stage B foods', () async {
      final List<Food> byChinese = await foodRepo.searchApprovedFoods(query: '西兰花');
      expect(byChinese.map((Food f) => f.id), <String>['food_broccoli']);

      // Legacy aliases: 鸡脯肉 -> 鸡胸肉, 地瓜 -> 红薯, 覆盆子 -> 树莓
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

      // Stage B new aliases & English search
      expect(
        (await foodRepo.searchApprovedFoods(query: '西红柿')).map((Food f) => f.id),
        <String>['food_tomato'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '鳄梨')).map((Food f) => f.id),
        <String>['food_avocado'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '奇异果')).map((Food f) => f.id),
        <String>['food_kiwifruit'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '洋芋')).map((Food f) => f.id),
        <String>['food_potato'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: '鸡心豆')).map((Food f) => f.id),
        <String>['food_chickpea'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: 'EVOO')).map((Food f) => f.id),
        <String>['food_extra_virgin_olive_oil'],
      );
      expect(
        (await foodRepo.searchApprovedFoods(query: 'salmon')).map((Food f) => f.id),
        <String>['food_salmon'],
      );

      final List<FoodCategory> cats = await foodRepo.getCategories();
      final FoodCategory highProtein = cats.firstWhere(
        (FoodCategory c) => c.id == 'high_protein',
      );
      final List<Food> highProteinFoods = await foodRepo.searchApprovedFoods(
        category: highProtein,
      );
      expect(highProteinFoods.length, greaterThanOrEqualTo(16));
      expect(
        highProteinFoods.every((Food f) => f.nutritionTags.contains('high_protein')),
        isTrue,
      );
    });

    test('supports category random across all 8 primary categories and high_protein tag filter', () async {
      final List<FoodCategory> randomCats = await foodRepo.getCategories(
        forRandomBar: true,
      );
      final List<Food> allFoods = await foodRepo.getApprovedFoods();
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(2026));
      const UserProfile profile = UserProfile();

      // 8 primary categories + 1 high_protein tag filter = 9 random bar categories
      expect(randomCats.length, 9);

      for (final FoodCategory category in randomCats) {
        String? previousId;
        final List<RandomHistoryEntry> history = <RandomHistoryEntry>[];
        for (int i = 0; i < 6; i++) {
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
              drawnAt: DateTime(2026, 12, 27, 12, i),
            ),
          );
        }
      }
    });

    test('preserves existing favorites and history when upgrading from 1.0.0-starter20 to 2.0.0-batch50', () async {
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'what_to_eat_upgrade_test_',
      );
      final String dbPath = '${tempDir.path}${Platform.pathSeparator}upgrade.db';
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

      // Build a simulated 1.0.0-starter20 payload (first 20 foods, egg previously in dairy_egg).
      final Map<String, dynamic> fullSeed =
          jsonDecode(seedJson) as Map<String, dynamic>;
      final List<dynamic> first20 = (fullSeed['foods'] as List<dynamic>)
          .take(20)
          .map((dynamic item) {
            final Map<String, dynamic> copy = Map<String, dynamic>.from(
              item as Map<String, dynamic>,
            );
            if (copy['id'] == 'food_egg') {
              copy['primaryCategoryId'] = 'dairy_egg';
            }
            return copy;
          })
          .toList(growable: false);
      final String legacyV1Seed = jsonEncode(<String, dynamic>{
        'seedVersion': '1.0.0-starter20',
        'categories': fullSeed['categories'],
        'foods': first20,
      });

      final DatabaseSeeder seeder = DatabaseSeeder(upgradeDb);
      final SqliteFoodRepository upgradeFoodRepo = SqliteFoodRepository(upgradeDb);
      final SqliteUserDataRepository upgradeUserRepo =
          SqliteUserDataRepository(upgradeDb);

      await seeder.ensureSeeded(jsonOverride: legacyV1Seed);
      expect((await upgradeFoodRepo.getApprovedFoods()).length, 20);

      // Save user favorites & history on v1.
      await upgradeUserRepo.addFavorite('food_chicken_breast');
      await upgradeUserRepo.addFavorite('food_egg');
      await upgradeUserRepo.addFavorite('food_greek_yogurt');
      await upgradeUserRepo.recordRandomDraw(
        foodId: 'food_egg',
        categoryFilterId: null,
      );

      // Upgrade to 2.0.0-batch50.
      await seeder.ensureSeeded(jsonOverride: seedJson);

      final List<Food> upgradedFoods = await upgradeFoodRepo.getApprovedFoods();
      expect(upgradedFoods.length, 50);

      final Set<String> preservedFavorites =
          await upgradeUserRepo.getFavoriteFoodIds();
      expect(
        preservedFavorites,
        <String>{'food_chicken_breast', 'food_egg', 'food_greek_yogurt'},
      );

      final Food? upgradedEgg = await upgradeFoodRepo.getFoodById('food_egg');
      expect(upgradedEgg, isNotNull);
      expect(upgradedEgg!.primaryCategoryId, 'meat_poultry');
      expect(upgradedEgg.imageAsset, 'assets/images/foods/food_egg.webp');

      final List<RandomHistoryEntry> history = await upgradeUserRepo
          .getRecentHistory(limit: 10);
      expect(history, isNotEmpty);
      expect(history.first.foodId, 'food_egg');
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
      expect(secondRun.favoriteIds, contains('food_salmon'));
      expect(secondRun.recentHistory, isNotEmpty);

      // Clear local user data must reset personal data while keeping catalog intact.
      await secondRun.clearAllLocalData();
      expect(secondRun.favoriteIds, isEmpty);
      expect(secondRun.recentHistory, isEmpty);
      expect(secondRun.profile.allergens, isEmpty);
      expect(secondRun.approvedFoods.length, 50);
    });
  });
}
