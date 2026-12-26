/// Constants for task T3.6-IAP-01: 7-day trial & lifetime Pro unlock system.
class EntitlementConstants {
  const EntitlementConstants._();

  /// Primary Apple App Store Non-Consumable IAP product ID (lifetime Pro).
  static const String proProductId = 'com.yinzhipeng.fitnessfood.pro';

  /// Optional Apple Guideline 3.1.1 Tier-0 Non-Consumable trial product ID.
  ///
  /// NOTE: Do NOT assume App Store Connect permits Price Tier 0 (free) on
  /// non-consumable IAPs for every account/price matrix. Treat this ID as an
  /// optional future binding only after confirming availability in App Store
  /// Connect; the core trial flow relies on [proProductId] as the sole required
  /// paid Non-Consumable product.
  static const String optionalTrialProductId =
      'com.yinzhipeng.fitnessfood.trial7d';

  /// Continuous free trial duration: 7 days = 168 hours.
  static const Duration trialDuration = Duration(hours: 168);

  /// Small tolerance for minor NTP / timezone clock adjustments before flagging
  /// backward system-clock tampering.
  static const Duration clockRollbackTolerance = Duration(minutes: 5);

  /// Timeout when checking StoreKit availability / product metadata on launch
  /// so offline devices never stall indefinitely.
  static const Duration storeQueryTimeout = Duration(seconds: 6);
}
