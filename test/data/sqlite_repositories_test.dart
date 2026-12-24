import 'dart:io';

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

  group('SQLite persistence, search, favorites, history, and restart restore', () {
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

    test('seeds 20 approved foods and database-driven categories idempotently', () async {
      final List<FoodCategory> categories = await foodRepo.getCategories();
      final List<Food> foods = await foodRepo.getApprovedFoods();
      expect(categories.length, 10);
      expect(foods.length, 20);

      // Re-seeding does not wipe user favorites or duplicate rows.
      await userDataRepo.addFavorite('food_chicken_breast');
      await DatabaseSeeder(appDatabase).ensureSeeded(jsonOverride: seedJson);
      expect((await foodRepo.getApprovedFoods()).length, 20);
      expect(await userDataRepo.getFavoriteFoodIds(), contains('food_chicken_breast'));
    });

    test('supports Chinese name, alias, and English search with category filters', () async {
      final List<Food> byChinese = await foodRepo.searchApprovedFoods(query: '西兰花');
      expect(byChinese.map((Food f) => f.id), <String>['food_broccoli']);

      // Alias searches: 鸡脯肉 -> 鸡胸肉, 地瓜 -> 红薯, 覆盆子 -> 树莓
      final List<Food> byAlias1 = await foodRepo.searchApprovedFoods(query: '鸡脯肉');
      expect(byAlias1.map((Food f) => f.id), <String>['food_chicken_breast']);

      final List<Food> byAlias2 = await foodRepo.searchApprovedFoods(query: '地瓜');
      expect(byAlias2.map((Food f) => f.id), <String>['food_sweet_potato']);

      final List<Food> byAlias3 = await foodRepo.searchApprovedFoods(query: '覆盆子');
      expect(byAlias3.map((Food f) => f.id), <String>['food_raspberry']);

      final List<Food> byEnglish = await foodRepo.searchApprovedFoods(query: 'salmon');
      expect(byEnglish.map((Food f) => f.id), <String>['food_salmon']);

      final List<FoodCategory> cats = await foodRepo.getCategories();
      final FoodCategory highProtein = cats.firstWhere(
        (FoodCategory c) => c.id == 'high_protein',
      );
      final List<Food> highProteinFoods = await foodRepo.searchApprovedFoods(
        category: highProtein,
      );
      expect(highProteinFoods.length, greaterThanOrEqualTo(8));
      expect(
        highProteinFoods.every((Food f) => f.nutritionTags.contains('high_protein')),
        isTrue,
      );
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
      expect(secondRun.approvedFoods.length, 20);
    });
  });
}
