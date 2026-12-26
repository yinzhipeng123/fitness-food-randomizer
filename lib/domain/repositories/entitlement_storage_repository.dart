import '../entities/entitlement.dart';

/// Persists trial timing and verified StoreKit Pro entitlement metadata.
///
/// Kept strictly separate from user profile/history storage so trial expiry
/// never deletes user data and clearing user profile/history never resets the
/// trial or removes a verified Pro unlock.
abstract class EntitlementStorageRepository {
  Future<TrialRecord> loadTrialRecord();

  Future<void> saveTrialRecord(TrialRecord record);

  Future<VerifiedProEntitlement?> loadVerifiedProEntitlement();

  Future<void> saveVerifiedProEntitlement(VerifiedProEntitlement? entitlement);
}
