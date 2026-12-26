import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/database/database_seeder.dart';
import '../data/repositories/shared_prefs_entitlement_storage_repository.dart';
import '../data/repositories/shared_prefs_user_preferences_repository.dart';
import '../data/repositories/sqlite_food_repository.dart';
import '../data/repositories/sqlite_user_data_repository.dart';
import '../data/services/storekit_purchase_service.dart';
import '../domain/repositories/entitlement_storage_repository.dart';
import '../domain/repositories/purchase_service.dart';
import '../domain/services/food_randomizer.dart';
import '../domain/services/nutrition_calculator.dart';
import '../presentation/controllers/app_controller.dart';
import '../presentation/controllers/entitlement_controller.dart';

class AppDependencies {
  AppDependencies({
    required this.appDatabase,
    required this.controller,
    required this.entitlementController,
    required this.purchaseService,
  });

  final AppDatabase appDatabase;
  final AppController controller;
  final EntitlementController entitlementController;
  final PurchaseService purchaseService;

  Future<void> dispose() async {
    entitlementController.dispose();
    purchaseService.dispose();
    controller.dispose();
    await appDatabase.close();
  }

  static Future<AppDependencies> bootstrap({
    AppDatabase? databaseOverride,
    String? seedJsonOverride,
    FoodRandomizer? randomizerOverride,
    EntitlementStorageRepository? entitlementStorageOverride,
    PurchaseService? purchaseServiceOverride,
    DateTime Function()? clockOverride,
    bool? debugToolsEnabledOverride,
  }) async {
    final AppDatabase db = databaseOverride ?? AppDatabase();
    final DatabaseSeeder seeder = DatabaseSeeder(db);
    await seeder.ensureSeeded(jsonOverride: seedJsonOverride);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SqliteFoodRepository foodRepo = SqliteFoodRepository(db);
    final SqliteUserDataRepository userDataRepo = SqliteUserDataRepository(db);
    final SharedPrefsUserPreferencesRepository prefRepo =
        SharedPrefsUserPreferencesRepository(prefs);

    final EntitlementStorageRepository entitlementStorage =
        entitlementStorageOverride ??
        SharedPrefsEntitlementStorageRepository(prefs);

    // Production builds ALWAYS use StoreKitPurchaseService (never mock).
    final PurchaseService purchaseService =
        purchaseServiceOverride ?? StoreKitPurchaseService();

    final EntitlementController entitlementController = EntitlementController(
      storageRepository: entitlementStorage,
      purchaseService: purchaseService,
      clock: clockOverride,
      // Compile-time kDebugMode guarantees Release builds never enable Debug tools.
      debugToolsEnabled: kDebugMode && (debugToolsEnabledOverride ?? true),
    );
    await entitlementController.initialize();

    final AppController controller = AppController(
      foodRepository: foodRepo,
      userDataRepository: userDataRepo,
      preferencesRepository: prefRepo,
      nutritionCalculator: const NutritionCalculator(),
      foodRandomizer: randomizerOverride ?? FoodRandomizer(),
    );
    await controller.initialize();

    return AppDependencies(
      appDatabase: db,
      controller: controller,
      entitlementController: entitlementController,
      purchaseService: purchaseService,
    );
  }
}
