import '../entities/entitlement.dart';

/// Platform-agnostic purchase & entitlement verification contract (T3.6-IAP-01).
abstract class PurchaseService {
  /// `true` only for mock/test implementations; always `false` for StoreKit.
  bool get isMockService;

  /// Stream of purchase/restore/revocation updates from the store.
  Stream<PurchaseEvent> get purchaseEvents;

  /// Checks whether the platform store (App Store / StoreKit) is available.
  Future<bool> isStoreAvailable();

  /// Queries real product metadata & localized price for lifetime Pro unlock.
  Future<ProductQueryResult> queryProProduct();

  /// Starts a non-consumable purchase flow for lifetime Pro unlock.
  Future<PurchaseActionResult> purchasePro();

  /// Triggers StoreKit / platform restore of previous non-consumable purchases.
  Future<PurchaseActionResult> restorePurchases();

  /// Verifies current entitlements against the store, including refund /
  /// revocation detection when StoreKit 2 is reachable.
  Future<EntitlementCheckResult> verifyCurrentEntitlements({
    VerifiedProEntitlement? cachedEntitlement,
  });

  void dispose();
}
