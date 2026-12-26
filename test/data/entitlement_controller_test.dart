import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:what_to_eat_today/core/constants/app_constants.dart';
import 'package:what_to_eat_today/core/constants/entitlement_constants.dart';
import 'package:what_to_eat_today/data/database/app_database.dart';
import 'package:what_to_eat_today/data/database/database_seeder.dart';
import 'package:what_to_eat_today/data/repositories/shared_prefs_entitlement_storage_repository.dart';
import 'package:what_to_eat_today/data/repositories/shared_prefs_user_preferences_repository.dart';
import 'package:what_to_eat_today/data/repositories/sqlite_food_repository.dart';
import 'package:what_to_eat_today/data/repositories/sqlite_user_data_repository.dart';
import 'package:what_to_eat_today/data/services/mock_purchase_service.dart';
import 'package:what_to_eat_today/domain/entities/entitlement.dart';
import 'package:what_to_eat_today/domain/services/food_randomizer.dart';
import 'package:what_to_eat_today/domain/services/nutrition_calculator.dart';
import 'package:what_to_eat_today/presentation/controllers/app_controller.dart';
import 'package:what_to_eat_today/presentation/controllers/entitlement_controller.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('EntitlementController & Storage Integration (T3.6-IAP-01)', () {
    test('persists trial across app restart, enforces expiry on lifecycle resume, and keeps user history/profile intact', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SharedPrefsEntitlementStorageRepository storage =
          SharedPrefsEntitlementStorageRepository(prefs);

      DateTime now = DateTime.utc(2026, 12, 27, 9, 0, 0);
      final MockPurchaseService mockStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );

      final EntitlementController firstSession = EntitlementController(
        storageRepository: storage,
        purchaseService: mockStore,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await firstSession.initialize();
      expect(firstSession.accessState, AccessState.notStarted);

      // Explicit click starts 168h trial
      await firstSession.startSevenDayTrial();
      expect(firstSession.accessState, AccessState.trialActive);
      expect(firstSession.snapshot.remainingTrialDaysCeil, 7);

      // Save real SQLite favorites, history, and profile during trial
      final AppDatabase db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      );
      final String seedJson = File(AppConstants.seedAssetPath).readAsStringSync();
      await DatabaseSeeder(db).ensureSeeded(jsonOverride: seedJson);
      final AppController appCtrl = AppController(
        foodRepository: SqliteFoodRepository(db),
        userDataRepository: SqliteUserDataRepository(db),
        preferencesRepository: SharedPrefsUserPreferencesRepository(prefs),
        nutritionCalculator: const NutritionCalculator(),
        foodRandomizer: FoodRandomizer(),
      );
      await appCtrl.initialize();
      await appCtrl.toggleFavorite('food_chicken_breast');
      await appCtrl.drawRandomFood();
      expect(appCtrl.favoriteIds, contains('food_chicken_breast'));
      expect(appCtrl.recentHistory, isNotEmpty);

      // Simulate backgrounding on Day 3
      now = now.add(const Duration(days: 3));
      await firstSession.onAppLifecycleChanged(AppLifecycleState.paused);
      firstSession.dispose();

      // Simulate app restart on Day 5 -> still active with 2 days left
      now = now.add(const Duration(days: 2));
      final MockPurchaseService secondMock = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController secondSession = EntitlementController(
        storageRepository: storage,
        purchaseService: secondMock,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await secondSession.initialize();
      expect(secondSession.accessState, AccessState.trialActive);
      expect(secondSession.snapshot.remainingTrialDaysCeil, 2);

      // Background -> foreground past 168h -> immediately TRIAL_EXPIRED
      await secondSession.onAppLifecycleChanged(AppLifecycleState.paused);
      now = now.add(const Duration(hours: 50));
      await secondSession.onAppLifecycleChanged(AppLifecycleState.resumed);
      expect(secondSession.accessState, AccessState.trialExpired);
      expect(secondSession.canAccessMainApp, isFalse);

      // Verify user history, favorites, and profile were NOT deleted by expiry
      expect(appCtrl.favoriteIds, contains('food_chicken_breast'));
      expect(appCtrl.recentHistory, isNotEmpty);

      // Clearing profile/history in AppController must NEVER reset expired trial!
      await appCtrl.clearAllLocalData();
      await secondSession.refreshAccessState();
      expect(secondSession.accessState, AccessState.trialExpired);

      secondSession.dispose();
      secondMock.dispose();
      mockStore.dispose();
      await db.close();
    });

    test('handles purchase cancel, failure, success, offline continuity, restore, and refund revocation', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SharedPrefsEntitlementStorageRepository storage =
          SharedPrefsEntitlementStorageRepository(prefs);

      DateTime now = DateTime.utc(2026, 12, 27, 10, 0, 0);
      await storage.saveTrialRecord(
        TrialRecord(
          trialStartedAtUtc: now.subtract(const Duration(hours: 200)),
          lastObservedUtc: now,
          cumulativeElapsedMs: const Duration(hours: 200).inMilliseconds,
        ),
      );

      final MockPurchaseService store = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController controller = EntitlementController(
        storageRepository: storage,
        purchaseService: store,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await controller.initialize();
      expect(controller.accessState, AccessState.trialExpired);
      expect(controller.snapshot.proProduct?.formattedPrice, isNotEmpty);

      // 1. User cancels purchase -> stays locked
      store.nextPurchaseOutcome = MockPurchaseOutcome.cancel;
      await controller.purchasePro();
      expect(controller.accessState, AccessState.trialExpired);
      expect(controller.snapshot.lastStatusMessage, contains('取消'));

      // 2. Purchase fails -> stays locked with error
      store.nextPurchaseOutcome = MockPurchaseOutcome.fail;
      await controller.purchasePro();
      expect(controller.accessState, AccessState.trialExpired);
      expect(controller.snapshot.lastErrorMessage, isNotNull);

      // 3. Restore with no prior purchase -> stays locked with honest message
      store.hasOwnedEntitlement = false;
      await controller.restorePurchases();
      expect(controller.accessState, AccessState.trialExpired);
      expect(controller.snapshot.lastStatusMessage, contains('未'));

      // 4. Purchase succeeds -> PRO_UNLOCKED & persisted
      store.nextPurchaseOutcome = MockPurchaseOutcome.succeed;
      await controller.purchasePro();
      await Future<void>.delayed(Duration.zero);
      expect(controller.accessState, AccessState.proUnlocked);
      expect(controller.canAccessMainApp, isTrue);
      expect(await storage.loadVerifiedProEntitlement(), isNotNull);

      // 5. Offline restart keeps verified Pro unlocked (does not falsely lock out)
      controller.dispose();
      final MockPurchaseService offlineStore = MockPurchaseService(
        storeAvailable: false,
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController offlineSession = EntitlementController(
        storageRepository: storage,
        purchaseService: offlineStore,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await offlineSession.initialize();
      expect(offlineSession.accessState, AccessState.proUnlocked);
      offlineSession.dispose();
      offlineStore.dispose();

      // 6. StoreKit query failure also preserves verified Pro cache safely
      final MockPurchaseService flakyStore = MockPurchaseService(
        simulateVerifyFailure: true,
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController flakySession = EntitlementController(
        storageRepository: storage,
        purchaseService: flakyStore,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await flakySession.initialize();
      expect(flakySession.accessState, AccessState.proUnlocked);
      flakySession.dispose();
      flakyStore.dispose();

      // 7. Refund / revocation immediately revokes Pro and re-locks expired trial
      final MockPurchaseService revokedStore = MockPurchaseService(
        hasOwnedEntitlement: false,
        isEntitlementRevoked: true,
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController revokedSession = EntitlementController(
        storageRepository: storage,
        purchaseService: revokedStore,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await revokedSession.initialize();
      expect(revokedSession.accessState, AccessState.trialExpired);
      expect(await storage.loadVerifiedProEntitlement(), isNull);

      // 8. Reinstall / restore purchase for legitimately entitled user
      revokedStore.isEntitlementRevoked = false;
      revokedStore.hasOwnedEntitlement = true;
      await revokedSession.restorePurchases();
      await Future<void>.delayed(Duration.zero);
      expect(revokedSession.accessState, AccessState.proUnlocked);

      revokedSession.dispose();
      revokedStore.dispose();
      store.dispose();
    });

    test('strictly isolates Debug simulation from production storage and disables Debug bypass when debugToolsEnabled=false', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SharedPrefsEntitlementStorageRepository storage =
          SharedPrefsEntitlementStorageRepository(prefs);

      final DateTime now = DateTime.utc(2026, 12, 27, 12, 0, 0);
      await storage.saveTrialRecord(
        TrialRecord(
          trialStartedAtUtc: now.subtract(const Duration(hours: 200)),
          lastObservedUtc: now,
          cumulativeElapsedMs: const Duration(hours: 200).inMilliseconds,
        ),
      );

      // A. Release-mode guard (debugToolsEnabled: false): all debug methods are no-op
      final MockPurchaseService releaseStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController releaseController = EntitlementController(
        storageRepository: storage,
        purchaseService: releaseStore,
        clock: () => now,
        debugToolsEnabled: false,
      );
      await releaseController.initialize();
      expect(releaseController.isDebugToolsAllowed, isFalse);
      expect(releaseController.accessState, AccessState.trialExpired);

      releaseController.debugSimulateFirstInstall();
      releaseController.debugSimulateTrialDay1();
      await releaseController.debugSimulatePurchaseSuccess();
      await releaseController.debugSimulateRestorePurchase();
      expect(releaseController.accessState, AccessState.trialExpired);
      expect(releaseController.isDebugSimulationActive, isFalse);
      releaseController.dispose();
      releaseStore.dispose();

      // B. Debug-mode simulation is isolated and NEVER pollutes production storage
      final MockPurchaseService prodStore = MockPurchaseService(
        entitlementSource: EntitlementSource.storeKitVerified,
        clock: () => now,
      );
      final EntitlementController debugController = EntitlementController(
        storageRepository: storage,
        purchaseService: prodStore,
        clock: () => now,
        debugToolsEnabled: true,
      );
      await debugController.initialize();
      expect(debugController.accessState, AccessState.trialExpired);

      await debugController.debugSimulatePurchaseSuccess();
      await Future<void>.delayed(Duration.zero);
      expect(debugController.accessState, AccessState.proUnlocked);
      expect(debugController.isDebugSimulationActive, isTrue);

      // Production storage must STILL have zero verified Pro entitlement!
      expect(await storage.loadVerifiedProEntitlement(), isNull);

      // Exiting Debug simulation immediately restores real TRIAL_EXPIRED state
      await debugController.debugExitSimulation();
      expect(debugController.isDebugSimulationActive, isFalse);
      expect(debugController.accessState, AccessState.trialExpired);

      // C. Reject tampered/raw SharedPreferences Pro cache & debugSimulated storage writes
      await storage.saveVerifiedProEntitlement(
        VerifiedProEntitlement(
          productId: EntitlementConstants.proProductId,
          purchasedAtUtc: now,
          verifiedAtUtc: now,
          source: EntitlementSource.debugSimulated,
          hasStoreVerificationPayload: true,
        ),
      );
      expect(await storage.loadVerifiedProEntitlement(), isNull);

      await prefs.setString(
        SharedPrefsEntitlementStorageRepository.verifiedProKey,
        jsonEncode(<String, dynamic>{
          'payload': <String, dynamic>{
            'productId': EntitlementConstants.proProductId,
            'purchasedAtUtc': now.toIso8601String(),
            'verifiedAtUtc': now.toIso8601String(),
            'source': 'storeKitVerified',
            'hasStoreVerificationPayload': true,
          },
          'checksum': 'deadbeef00000000',
        }),
      );
      expect(await storage.loadVerifiedProEntitlement(), isNull);

      debugController.dispose();
      prodStore.dispose();
    });
  });
}
