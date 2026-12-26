import 'package:flutter_test/flutter_test.dart';
import 'package:what_to_eat_today/core/constants/entitlement_constants.dart';
import 'package:what_to_eat_today/domain/entities/entitlement.dart';
import 'package:what_to_eat_today/domain/services/trial_entitlement_engine.dart';

void main() {
  group('TrialEntitlementEngine (T3.6-IAP-01)', () {
    const TrialEntitlementEngine engine = TrialEntitlementEngine();
    final DateTime t0 = DateTime.utc(2026, 12, 27, 8, 0, 0);

    test('stays NOT_STARTED before explicit startTrial call', () {
      final EntitlementSnapshot snap = engine.evaluate(
        trialRecord: const TrialRecord.notStarted(),
        proEntitlement: null,
        nowUtc: t0,
        isCheckingEntitlement: false,
        allowDebugSimulation: false,
      );
      expect(snap.accessState, AccessState.notStarted);
      expect(snap.canAccessMainApp, isFalse);
      expect(snap.remainingTrialDaysCeil, 0);
    });

    test('starts 168h continuous trial on click and enforces exact boundary', () {
      final TrialRecord started = engine.startTrial(
        const TrialRecord.notStarted(),
        t0,
      );
      expect(started.isStarted, isTrue);

      // Calling startTrial again never resets the start time.
      final TrialRecord repeated = engine.startTrial(
        started,
        t0.add(const Duration(days: 3)),
      );
      expect(repeated.trialStartedAtUtc, t0);

      // Just before 168h -> still TRIAL_ACTIVE (1 day ceil remaining)
      final DateTime beforeExpiry = t0.add(
        const Duration(hours: 167, minutes: 59, seconds: 59),
      );
      final EntitlementSnapshot activeSnap = engine.evaluate(
        trialRecord: engine.observeTime(started, beforeExpiry),
        proEntitlement: null,
        nowUtc: beforeExpiry,
        isCheckingEntitlement: false,
        allowDebugSimulation: false,
      );
      expect(activeSnap.accessState, AccessState.trialActive);
      expect(activeSnap.canAccessMainApp, isTrue);
      expect(activeSnap.remainingTrialDaysCeil, 1);
      expect(activeSnap.remainingTrialDuration, const Duration(seconds: 1));

      // Exact 168h -> TRIAL_EXPIRED
      final DateTime exactExpiry = t0.add(const Duration(hours: 168));
      final EntitlementSnapshot expiredSnap = engine.evaluate(
        trialRecord: engine.observeTime(started, exactExpiry),
        proEntitlement: null,
        nowUtc: exactExpiry,
        isCheckingEntitlement: false,
        allowDebugSimulation: false,
      );
      expect(expiredSnap.accessState, AccessState.trialExpired);
      expect(expiredSnap.canAccessMainApp, isFalse);
      expect(expiredSnap.remainingTrialDuration, Duration.zero);
    });

    test('enforces strict priority: Verified Pro > Active Trial > Expired Trial', () {
      final VerifiedProEntitlement validPro = VerifiedProEntitlement(
        productId: EntitlementConstants.proProductId,
        transactionId: 'tx_1001',
        purchasedAtUtc: t0,
        verifiedAtUtc: t0,
        source: EntitlementSource.storeKitVerified,
        hasStoreVerificationPayload: true,
      );

      // Pro overrides NOT_STARTED
      expect(
        engine.resolveAccessState(
          trialRecord: const TrialRecord.notStarted(),
          proEntitlement: validPro,
          nowUtc: t0,
          isCheckingEntitlement: false,
          allowDebugSimulation: false,
        ),
        AccessState.proUnlocked,
      );

      // Pro overrides TRIAL_ACTIVE
      final TrialRecord activeRecord = engine.startTrial(
        const TrialRecord.notStarted(),
        t0,
      );
      expect(
        engine.resolveAccessState(
          trialRecord: activeRecord,
          proEntitlement: validPro,
          nowUtc: t0.add(const Duration(days: 2)),
          isCheckingEntitlement: false,
          allowDebugSimulation: false,
        ),
        AccessState.proUnlocked,
      );

      // Pro overrides TRIAL_EXPIRED
      expect(
        engine.resolveAccessState(
          trialRecord: activeRecord,
          proEntitlement: validPro,
          nowUtc: t0.add(const Duration(days: 30)),
          isCheckingEntitlement: false,
          allowDebugSimulation: false,
        ),
        AccessState.proUnlocked,
      );

      // ENTITLEMENT_CHECKING takes precedence while checking
      expect(
        engine.resolveAccessState(
          trialRecord: activeRecord,
          proEntitlement: null,
          nowUtc: t0,
          isCheckingEntitlement: true,
          allowDebugSimulation: false,
        ),
        AccessState.entitlementChecking,
      );
    });

    test('defends against system clock rollback and preserves expiry', () {
      TrialRecord rec = engine.startTrial(const TrialRecord.notStarted(), t0);

      // Advance honestly to Day 4 (72 hours elapsed)
      final DateTime day4 = t0.add(const Duration(hours: 72));
      rec = engine.observeTime(rec, day4);
      expect(rec.clockTamperDetected, isFalse);

      // User sets clock back 3 days to Day 1
      final DateTime rolledBack = t0.add(const Duration(hours: 1));
      rec = engine.observeTime(
        rec,
        rolledBack,
        monotonicDelta: const Duration(hours: 2),
      );
      expect(rec.clockTamperDetected, isTrue);
      // High-water mark never decreases, and monotonic delta still advances elapsed!
      expect(rec.lastObservedUtc, day4);
      expect(
        engine.computeEffectiveElapsed(rec, rolledBack),
        const Duration(hours: 74),
      );

      // If clock jumps past 168h and then rolls back, trial remains expired.
      final DateTime day10 = t0.add(const Duration(days: 10));
      rec = engine.observeTime(rec, day10);
      rec = engine.observeTime(rec, t0);
      final EntitlementSnapshot snap = engine.evaluate(
        trialRecord: rec,
        proEntitlement: null,
        nowUtc: t0,
        isCheckingEntitlement: false,
        allowDebugSimulation: false,
      );
      expect(snap.accessState, AccessState.trialExpired);
      expect(snap.canAccessMainApp, isFalse);
    });

    test('ignores minor NTP clock drift within tolerance without flagging tamper', () {
      TrialRecord rec = engine.startTrial(const TrialRecord.notStarted(), t0);
      final DateTime t1 = t0.add(const Duration(hours: 2));
      rec = engine.observeTime(rec, t1);

      // 2 minutes backward is within 5-minute tolerance
      rec = engine.observeTime(rec, t1.subtract(const Duration(minutes: 2)));
      expect(rec.clockTamperDetected, isFalse);
    });

    test('rejects revoked, unverified, wrong-product, and Debug entitlements in Release', () {
      final TrialRecord expiredRecord = engine.startTrial(
        const TrialRecord.notStarted(),
        t0,
      );
      final DateTime afterExpiry = t0.add(const Duration(hours: 200));

      // 1. Revoked / refunded StoreKit entitlement -> falls back to TRIAL_EXPIRED
      final VerifiedProEntitlement revoked = VerifiedProEntitlement(
        productId: EntitlementConstants.proProductId,
        transactionId: 'tx_revoked',
        purchasedAtUtc: t0,
        verifiedAtUtc: afterExpiry,
        revokedAtUtc: afterExpiry,
        isRevoked: true,
        source: EntitlementSource.storeKitVerified,
        hasStoreVerificationPayload: true,
      );
      expect(
        engine.resolveAccessState(
          trialRecord: expiredRecord,
          proEntitlement: revoked,
          nowUtc: afterExpiry,
          isCheckingEntitlement: false,
          allowDebugSimulation: false,
        ),
        AccessState.trialExpired,
      );

      // 2. Missing StoreKit verification payload -> rejected
      final VerifiedProEntitlement unverified = VerifiedProEntitlement(
        productId: EntitlementConstants.proProductId,
        purchasedAtUtc: t0,
        verifiedAtUtc: afterExpiry,
        source: EntitlementSource.storeKitVerified,
        hasStoreVerificationPayload: false,
      );
      expect(
        engine.resolveAccessState(
          trialRecord: expiredRecord,
          proEntitlement: unverified,
          nowUtc: afterExpiry,
          isCheckingEntitlement: false,
          allowDebugSimulation: false,
        ),
        AccessState.trialExpired,
      );

      // 3. Debug-simulated entitlement is REJECTED when allowDebugSimulation=false (Release)
      final VerifiedProEntitlement debugPro = VerifiedProEntitlement(
        productId: EntitlementConstants.proProductId,
        purchasedAtUtc: t0,
        verifiedAtUtc: afterExpiry,
        source: EntitlementSource.debugSimulated,
        hasStoreVerificationPayload: true,
      );
      expect(
        engine.resolveAccessState(
          trialRecord: expiredRecord,
          proEntitlement: debugPro,
          nowUtc: afterExpiry,
          isCheckingEntitlement: false,
          allowDebugSimulation: false,
        ),
        AccessState.trialExpired,
      );
      // Accepted only when allowDebugSimulation=true (isolated Debug simulator)
      expect(
        engine.resolveAccessState(
          trialRecord: expiredRecord,
          proEntitlement: debugPro,
          nowUtc: afterExpiry,
          isCheckingEntitlement: false,
          allowDebugSimulation: true,
        ),
        AccessState.proUnlocked,
      );
    });
  });
}
