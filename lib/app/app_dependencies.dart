import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/database/database_seeder.dart';
import '../data/repositories/shared_prefs_user_preferences_repository.dart';
import '../data/repositories/sqlite_food_repository.dart';
import '../data/repositories/sqlite_user_data_repository.dart';
import '../domain/services/food_randomizer.dart';
import '../domain/services/nutrition_calculator.dart';
import '../presentation/controllers/app_controller.dart';

class AppDependencies {
  AppDependencies({
    required this.appDatabase,
    required this.controller,
  });

  final AppDatabase appDatabase;
  final AppController controller;

  static Future<AppDependencies> bootstrap({
    AppDatabase? databaseOverride,
    String? seedJsonOverride,
    FoodRandomizer? randomizerOverride,
  }) async {
    final AppDatabase db = databaseOverride ?? AppDatabase();
    final DatabaseSeeder seeder = DatabaseSeeder(db);
    await seeder.ensureSeeded(jsonOverride: seedJsonOverride);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SqliteFoodRepository foodRepo = SqliteFoodRepository(db);
    final SqliteUserDataRepository userDataRepo = SqliteUserDataRepository(db);
    final SharedPrefsUserPreferencesRepository prefRepo =
        SharedPrefsUserPreferencesRepository(prefs);

    final AppController controller = AppController(
      foodRepository: foodRepo,
      userDataRepository: userDataRepo,
      preferencesRepository: prefRepo,
      nutritionCalculator: const NutritionCalculator(),
      foodRandomizer: randomizerOverride ?? FoodRandomizer(),
    );
    await controller.initialize();

    return AppDependencies(appDatabase: db, controller: controller);
  }
}
