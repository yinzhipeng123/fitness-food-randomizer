import '../../core/constants/entitlement_constants.dart';

/// Top-level access state machine for task T3.6-IAP-01.
enum AccessState {
  notStarted,
  trialActive,
  trialExpired,
  proUnlocked,
  entitlementChecking;

  String get code => switch (this) {
    AccessState.notStarted => 'NOT_STARTED',
    AccessState.trialActive => 'TRIAL_ACTIVE',
    AccessState.trialExpired => 'TRIAL_EXPIRED',
    AccessState.proUnlocked => 'PRO_UNLOCKED',
    AccessState.entitlementChecking => 'ENTITLEMENT_CHECKING',
  };

  /// Only an active trial or verified permanent Pro unlock grants entry to the
  /// main application shell.
  bool get canAccessMainApp =>
      this == AccessState.trialActive || this == AccessState.proUnlocked;
}

/// Origin of a Pro entitlement.
///
/// [debugSimulated] MUST NEVER be trusted outside Debug builds.
enum EntitlementSource {
  none,
  storeKitVerified,
  debugSimulated;

  static EntitlementSource fromCode(String? value) {
    return switch (value) {
      'storeKitVerified' => EntitlementSource.storeKitVerified,
      'debugSimulated' => EntitlementSource.debugSimulated,
      _ => EntitlementSource.none,
    };
  }
}

/// Product details queried from App Store / StoreKit (never hardcoded price).
class StoreProductInfo {
  const StoreProductInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.formattedPrice,
    this.rawPrice,
    this.currencyCode,
    this.isStoreLive = true,
  });

  final String id;
  final String title;
  final String description;
  final String formattedPrice;
  final double? rawPrice;
  final String? currencyCode;

  /// `true` only when fetched from real StoreKit / platform store.
  final bool isStoreLive;
}

enum ProductQueryStatus {
  idle,
  loading,
  loaded,
  notFound,
  storeUnavailable,
  error,
}

class ProductQueryResult {
  const ProductQueryResult({
    required this.status,
    this.product,
    this.message,
  });

  final ProductQueryStatus status;
  final StoreProductInfo? product;
  final String? message;
}

enum PurchaseEventType {
  purchased,
  restored,
  pending,
  canceled,
  failed,
  revoked,
}

class PurchaseEvent {
  const PurchaseEvent({
    required this.type,
    this.entitlement,
    this.message,
    this.errorCode,
  });

  final PurchaseEventType type;
  final VerifiedProEntitlement? entitlement;
  final String? message;
  final String? errorCode;
}

enum PurchaseActionStatus {
  initiated,
  completed,
  canceled,
  failed,
  storeUnavailable,
  productNotFound,
}

class PurchaseActionResult {
  const PurchaseActionResult({
    required this.status,
    this.message,
  });

  final PurchaseActionStatus status;
  final String? message;
}

enum EntitlementCheckStatus {
  entitled,
  notEntitled,
  revoked,
  storeUnavailable,
  queryFailed,
}

class EntitlementCheckResult {
  const EntitlementCheckResult({
    required this.status,
    this.entitlement,
    this.message,
  });

  final EntitlementCheckStatus status;
  final VerifiedProEntitlement? entitlement;
  final String? message;
}

/// Verified non-consumable lifetime Pro entitlement record.
class VerifiedProEntitlement {
  const VerifiedProEntitlement({
    required this.productId,
    required this.purchasedAtUtc,
    required this.verifiedAtUtc,
    required this.source,
    this.transactionId,
    this.originalTransactionId,
    this.revokedAtUtc,
    this.isRevoked = false,
    this.hasStoreVerificationPayload = false,
  });

  final String productId;
  final String? transactionId;
  final String? originalTransactionId;
  final DateTime purchasedAtUtc;
  final DateTime verifiedAtUtc;
  final DateTime? revokedAtUtc;
  final bool isRevoked;
  final EntitlementSource source;
  final bool hasStoreVerificationPayload;

  bool isValidFor({required bool allowDebugSimulation}) {
    if (isRevoked || revokedAtUtc != null) {
      return false;
    }
    if (productId != EntitlementConstants.proProductId) {
      return false;
    }
    if (source == EntitlementSource.storeKitVerified) {
      return hasStoreVerificationPayload;
    }
    if (source == EntitlementSource.debugSimulated) {
      return allowDebugSimulation;
    }
    return false;
  }

  VerifiedProEntitlement copyWith({
    String? productId,
    String? transactionId,
    String? originalTransactionId,
    DateTime? purchasedAtUtc,
    DateTime? verifiedAtUtc,
    DateTime? revokedAtUtc,
    bool? isRevoked,
    EntitlementSource? source,
    bool? hasStoreVerificationPayload,
  }) {
    return VerifiedProEntitlement(
      productId: productId ?? this.productId,
      transactionId: transactionId ?? this.transactionId,
      originalTransactionId:
          originalTransactionId ?? this.originalTransactionId,
      purchasedAtUtc: purchasedAtUtc ?? this.purchasedAtUtc,
      verifiedAtUtc: verifiedAtUtc ?? this.verifiedAtUtc,
      revokedAtUtc: revokedAtUtc ?? this.revokedAtUtc,
      isRevoked: isRevoked ?? this.isRevoked,
      source: source ?? this.source,
      hasStoreVerificationPayload:
          hasStoreVerificationPayload ?? this.hasStoreVerificationPayload,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'productId': productId,
      'transactionId': transactionId,
      'originalTransactionId': originalTransactionId,
      'purchasedAtUtc': purchasedAtUtc.toUtc().toIso8601String(),
      'verifiedAtUtc': verifiedAtUtc.toUtc().toIso8601String(),
      'revokedAtUtc': revokedAtUtc?.toUtc().toIso8601String(),
      'isRevoked': isRevoked,
      'source': source.name,
      'hasStoreVerificationPayload': hasStoreVerificationPayload,
    };
  }

  factory VerifiedProEntitlement.fromJson(Map<String, dynamic> json) {
    final DateTime? purchasedAt = DateTime.tryParse(
      json['purchasedAtUtc'] as String? ?? '',
    )?.toUtc();
    final DateTime? verifiedAt = DateTime.tryParse(
      json['verifiedAtUtc'] as String? ?? '',
    )?.toUtc();
    if (purchasedAt == null || verifiedAt == null) {
      throw const FormatException('Invalid VerifiedProEntitlement timestamps');
    }
    final String? revokedRaw = json['revokedAtUtc'] as String?;
    return VerifiedProEntitlement(
      productId: json['productId'] as String? ?? '',
      transactionId: json['transactionId'] as String?,
      originalTransactionId: json['originalTransactionId'] as String?,
      purchasedAtUtc: purchasedAt,
      verifiedAtUtc: verifiedAt,
      revokedAtUtc: revokedRaw == null
          ? null
          : DateTime.tryParse(revokedRaw)?.toUtc(),
      isRevoked: json['isRevoked'] as bool? ?? false,
      source: EntitlementSource.fromCode(json['source'] as String?),
      hasStoreVerificationPayload:
          json['hasStoreVerificationPayload'] as bool? ?? false,
    );
  }
}

/// Persisted 168-hour trial record with monotonic high-water-mark protection
/// against system-clock rollback tampering.
class TrialRecord {
  const TrialRecord({
    this.trialStartedAtUtc,
    this.lastObservedUtc,
    this.cumulativeElapsedMs = 0,
    this.clockTamperDetected = false,
  });

  const TrialRecord.notStarted()
    : trialStartedAtUtc = null,
      lastObservedUtc = null,
      cumulativeElapsedMs = 0,
      clockTamperDetected = false;

  final DateTime? trialStartedAtUtc;
  final DateTime? lastObservedUtc;
  final int cumulativeElapsedMs;
  final bool clockTamperDetected;

  bool get isStarted => trialStartedAtUtc != null;

  DateTime? get nominalExpiresAtUtc =>
      trialStartedAtUtc?.add(EntitlementConstants.trialDuration);

  TrialRecord copyWith({
    DateTime? trialStartedAtUtc,
    DateTime? lastObservedUtc,
    int? cumulativeElapsedMs,
    bool? clockTamperDetected,
  }) {
    return TrialRecord(
      trialStartedAtUtc: trialStartedAtUtc ?? this.trialStartedAtUtc,
      lastObservedUtc: lastObservedUtc ?? this.lastObservedUtc,
      cumulativeElapsedMs: cumulativeElapsedMs ?? this.cumulativeElapsedMs,
      clockTamperDetected: clockTamperDetected ?? this.clockTamperDetected,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'trialStartedAtUtc': trialStartedAtUtc?.toUtc().toIso8601String(),
      'lastObservedUtc': lastObservedUtc?.toUtc().toIso8601String(),
      'cumulativeElapsedMs': cumulativeElapsedMs,
      'clockTamperDetected': clockTamperDetected,
    };
  }

  factory TrialRecord.fromJson(Map<String, dynamic> json) {
    final String? startedRaw = json['trialStartedAtUtc'] as String?;
    final String? observedRaw = json['lastObservedUtc'] as String?;
    return TrialRecord(
      trialStartedAtUtc: startedRaw == null
          ? null
          : DateTime.tryParse(startedRaw)?.toUtc(),
      lastObservedUtc: observedRaw == null
          ? null
          : DateTime.tryParse(observedRaw)?.toUtc(),
      cumulativeElapsedMs: (json['cumulativeElapsedMs'] as num?)?.toInt() ?? 0,
      clockTamperDetected: json['clockTamperDetected'] as bool? ?? false,
    );
  }
}

/// Complete immutable UI-ready snapshot of entitlement and trial status.
class EntitlementSnapshot {
  const EntitlementSnapshot({
    required this.accessState,
    required this.trialRecord,
    required this.remainingTrialDuration,
    required this.evaluatedAtUtc,
    this.proEntitlement,
    this.proProduct,
    this.productQueryStatus = ProductQueryStatus.idle,
    this.isPurchaseInProgress = false,
    this.isRestoring = false,
    this.isStoreAvailable = false,
    this.isDebugSimulationActive = false,
    this.lastErrorMessage,
    this.lastStatusMessage,
  });

  final AccessState accessState;
  final TrialRecord trialRecord;
  final Duration remainingTrialDuration;
  final DateTime evaluatedAtUtc;
  final VerifiedProEntitlement? proEntitlement;
  final StoreProductInfo? proProduct;
  final ProductQueryStatus productQueryStatus;
  final bool isPurchaseInProgress;
  final bool isRestoring;
  final bool isStoreAvailable;
  final bool isDebugSimulationActive;
  final String? lastErrorMessage;
  final String? lastStatusMessage;

  bool get canAccessMainApp => accessState.canAccessMainApp;

  bool get isLoadingProduct => productQueryStatus == ProductQueryStatus.loading;

  /// Remaining whole days rounded up (1..7 while active, 0 when expired or not started).
  int get remainingTrialDaysCeil {
    if (accessState != AccessState.trialActive ||
        remainingTrialDuration <= Duration.zero) {
      return 0;
    }
    return (remainingTrialDuration.inSeconds / Duration.secondsPerDay)
        .ceil()
        .clamp(1, 7);
  }

  /// Remaining whole hours rounded up (used when under 24 hours left).
  int get remainingTrialHoursCeil {
    if (accessState != AccessState.trialActive ||
        remainingTrialDuration <= Duration.zero) {
      return 0;
    }
    return (remainingTrialDuration.inSeconds / Duration.secondsPerHour)
        .ceil()
        .clamp(1, 168);
  }

  /// Current 1-based trial day (1..7) while active.
  int get currentTrialDayNumber {
    if (accessState != AccessState.trialActive) {
      return 0;
    }
    final Duration elapsed =
        EntitlementConstants.trialDuration - remainingTrialDuration;
    final int dayIndex = elapsed.inDays + 1;
    return dayIndex.clamp(1, 7);
  }

  /// Compact badge copy for home screen during active trial.
  String get remainingTrialBadgeText {
    if (accessState != AccessState.trialActive) {
      return '';
    }
    if (remainingTrialDuration < const Duration(hours: 24)) {
      return '免费试用 · 剩余约 $remainingTrialHoursCeil 小时';
    }
    return '免费试用 · 剩余 $remainingTrialDaysCeil 天';
  }

  EntitlementSnapshot copyWith({
    AccessState? accessState,
    TrialRecord? trialRecord,
    Duration? remainingTrialDuration,
    DateTime? evaluatedAtUtc,
    VerifiedProEntitlement? proEntitlement,
    bool clearProEntitlement = false,
    StoreProductInfo? proProduct,
    bool clearProProduct = false,
    ProductQueryStatus? productQueryStatus,
    bool? isPurchaseInProgress,
    bool? isRestoring,
    bool? isStoreAvailable,
    bool? isDebugSimulationActive,
    String? lastErrorMessage,
    bool clearLastError = false,
    String? lastStatusMessage,
    bool clearLastStatus = false,
  }) {
    return EntitlementSnapshot(
      accessState: accessState ?? this.accessState,
      trialRecord: trialRecord ?? this.trialRecord,
      remainingTrialDuration:
          remainingTrialDuration ?? this.remainingTrialDuration,
      evaluatedAtUtc: evaluatedAtUtc ?? this.evaluatedAtUtc,
      proEntitlement: clearProEntitlement
          ? null
          : (proEntitlement ?? this.proEntitlement),
      proProduct: clearProProduct ? null : (proProduct ?? this.proProduct),
      productQueryStatus: productQueryStatus ?? this.productQueryStatus,
      isPurchaseInProgress: isPurchaseInProgress ?? this.isPurchaseInProgress,
      isRestoring: isRestoring ?? this.isRestoring,
      isStoreAvailable: isStoreAvailable ?? this.isStoreAvailable,
      isDebugSimulationActive:
          isDebugSimulationActive ?? this.isDebugSimulationActive,
      lastErrorMessage: clearLastError
          ? null
          : (lastErrorMessage ?? this.lastErrorMessage),
      lastStatusMessage: clearLastStatus
          ? null
          : (lastStatusMessage ?? this.lastStatusMessage),
    );
  }
}
