import '../../core/constants/entitlement_constants.dart';
import '../entities/entitlement.dart';

/// Pure-Dart state machine governing 7-day (168h) trial & lifetime Pro access.
///
/// Priority:
/// 1. Verified permanent Pro entitlement (`PRO_UNLOCKED`)
/// 2. Active 168-hour trial (`TRIAL_ACTIVE`)
/// 3. Expired trial (`TRIAL_EXPIRED`)
/// (with `ENTITLEMENT_CHECKING` during active verification before unlock, and
/// `NOT_STARTED` before the user clicks "开始 7 天免费体验").
class TrialEntitlementEngine {
  const TrialEntitlementEngine({
    this.trialDuration = EntitlementConstants.trialDuration,
    this.clockRollbackTolerance = EntitlementConstants.clockRollbackTolerance,
  });

  final Duration trialDuration;
  final Duration clockRollbackTolerance;

  /// Starts the 168-hour trial timer strictly on explicit user opt-in.
  ///
  /// Idempotent: if a trial was already started, returns [current] unchanged so
  /// calling it again can never reset or extend an existing trial.
  TrialRecord startTrial(TrialRecord current, DateTime nowUtc) {
    final DateTime utcNow = nowUtc.toUtc();
    if (current.isStarted) {
      return observeTime(current, utcNow);
    }
    return TrialRecord(
      trialStartedAtUtc: utcNow,
      lastObservedUtc: utcNow,
      cumulativeElapsedMs: 0,
      clockTamperDetected: false,
    );
  }

  /// Advances the monotonic high-water mark and elapsed duration safely.
  ///
  /// If the user rolls the system clock backward beyond [clockRollbackTolerance],
  /// [lastObservedUtc] never decreases and [cumulativeElapsedMs] continues to
  /// accumulate via [monotonicDelta], preventing clock rollback from extending
  /// the 168-hour trial window.
  TrialRecord observeTime(
    TrialRecord current,
    DateTime nowUtc, {
    Duration monotonicDelta = Duration.zero,
  }) {
    if (!current.isStarted) {
      return current;
    }
    final DateTime utcNow = nowUtc.toUtc();
    final DateTime startedAt = current.trialStartedAtUtc!.toUtc();
    final DateTime previousObserved =
        current.lastObservedUtc?.toUtc() ?? startedAt;

    final bool rolledBack = utcNow.isBefore(
      previousObserved.subtract(clockRollbackTolerance),
    );
    final bool tamperFlag = current.clockTamperDetected || rolledBack;

    final DateTime nextHighWater = utcNow.isAfter(previousObserved)
        ? utcNow
        : previousObserved;

    final int wallElapsedMs = nextHighWater.isAfter(startedAt)
        ? nextHighWater.difference(startedAt).inMilliseconds
        : 0;
    final int safeDeltaMs = monotonicDelta.inMilliseconds > 0
        ? monotonicDelta.inMilliseconds
        : 0;
    final int monotonicAccumulatedMs = current.cumulativeElapsedMs + safeDeltaMs;
    final int nextCumulativeMs = wallElapsedMs > monotonicAccumulatedMs
        ? wallElapsedMs
        : monotonicAccumulatedMs;

    return TrialRecord(
      trialStartedAtUtc: startedAt,
      lastObservedUtc: nextHighWater,
      cumulativeElapsedMs: nextCumulativeMs,
      clockTamperDetected: tamperFlag,
    );
  }

  /// Effective elapsed trial duration using both high-water wall clock and
  /// accumulated monotonic milliseconds.
  Duration computeEffectiveElapsed(TrialRecord record, DateTime nowUtc) {
    if (!record.isStarted) {
      return Duration.zero;
    }
    final DateTime startedAt = record.trialStartedAtUtc!.toUtc();
    final DateTime utcNow = nowUtc.toUtc();
    final DateTime highWater = record.lastObservedUtc?.toUtc() ?? startedAt;
    final DateTime effectiveNow = utcNow.isAfter(highWater)
        ? utcNow
        : highWater;

    final int wallMs = effectiveNow.isAfter(startedAt)
        ? effectiveNow.difference(startedAt).inMilliseconds
        : 0;
    final int effectiveMs = wallMs > record.cumulativeElapsedMs
        ? wallMs
        : record.cumulativeElapsedMs;
    return Duration(milliseconds: effectiveMs);
  }

  Duration computeRemainingTrial(TrialRecord record, DateTime nowUtc) {
    if (!record.isStarted) {
      return trialDuration;
    }
    final Duration elapsed = computeEffectiveElapsed(record, nowUtc);
    final Duration remaining = trialDuration - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Evaluates the authoritative [AccessState] following strict priority:
  /// Verified Pro > Active Trial > Expired Trial (or Not Started).
  AccessState resolveAccessState({
    required TrialRecord trialRecord,
    required VerifiedProEntitlement? proEntitlement,
    required DateTime nowUtc,
    required bool isCheckingEntitlement,
    required bool allowDebugSimulation,
  }) {
    if (isCheckingEntitlement) {
      return AccessState.entitlementChecking;
    }

    if (proEntitlement != null &&
        proEntitlement.isValidFor(allowDebugSimulation: allowDebugSimulation)) {
      return AccessState.proUnlocked;
    }

    if (!trialRecord.isStarted) {
      return AccessState.notStarted;
    }

    final Duration elapsed = computeEffectiveElapsed(trialRecord, nowUtc);
    if (elapsed < trialDuration) {
      return AccessState.trialActive;
    }
    return AccessState.trialExpired;
  }

  /// Evaluates a full [EntitlementSnapshot].
  EntitlementSnapshot evaluate({
    required TrialRecord trialRecord,
    required VerifiedProEntitlement? proEntitlement,
    required DateTime nowUtc,
    required bool isCheckingEntitlement,
    required bool allowDebugSimulation,
    StoreProductInfo? proProduct,
    ProductQueryStatus productQueryStatus = ProductQueryStatus.idle,
    bool isPurchaseInProgress = false,
    bool isRestoring = false,
    bool isStoreAvailable = false,
    bool isDebugSimulationActive = false,
    String? lastErrorMessage,
    String? lastStatusMessage,
  }) {
    final DateTime utcNow = nowUtc.toUtc();
    final AccessState state = resolveAccessState(
      trialRecord: trialRecord,
      proEntitlement: proEntitlement,
      nowUtc: utcNow,
      isCheckingEntitlement: isCheckingEntitlement,
      allowDebugSimulation: allowDebugSimulation,
    );
    final Duration remaining = state == AccessState.trialActive
        ? computeRemainingTrial(trialRecord, utcNow)
        : Duration.zero;

    return EntitlementSnapshot(
      accessState: state,
      trialRecord: trialRecord,
      remainingTrialDuration: remaining,
      evaluatedAtUtc: utcNow,
      proEntitlement: proEntitlement,
      proProduct: proProduct,
      productQueryStatus: productQueryStatus,
      isPurchaseInProgress: isPurchaseInProgress,
      isRestoring: isRestoring,
      isStoreAvailable: isStoreAvailable,
      isDebugSimulationActive: isDebugSimulationActive,
      lastErrorMessage: lastErrorMessage,
      lastStatusMessage: lastStatusMessage,
    );
  }
}
