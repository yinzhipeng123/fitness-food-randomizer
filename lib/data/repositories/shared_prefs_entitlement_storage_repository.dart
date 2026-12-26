import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/entitlement_storage_repository.dart';

/// Persists trial timing and StoreKit-verified entitlement cache in
/// [SharedPreferences], completely isolated from user profile/history keys
/// and Debug simulation overrides.
class SharedPrefsEntitlementStorageRepository
    implements EntitlementStorageRepository {
  SharedPrefsEntitlementStorageRepository(this._prefs);

  static const String trialRecordKey = 'entitlement_trial_record_v1';
  static const String verifiedProKey = 'entitlement_verified_pro_v1';
  static const String _integritySalt = 'what_to_eat_today_t36_iap_01_v1';

  final SharedPreferences _prefs;

  @override
  Future<TrialRecord> loadTrialRecord() async {
    final String? raw = _prefs.getString(trialRecordKey);
    if (raw == null || raw.isEmpty) {
      return const TrialRecord.notStarted();
    }
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, dynamic>? payload =
          decoded['payload'] as Map<String, dynamic>?;
      final String? checksum = decoded['checksum'] as String?;
      if (payload == null || checksum == null) {
        return const TrialRecord.notStarted();
      }
      final String expected = _computeChecksum(jsonEncode(payload));
      if (checksum != expected) {
        // Tampered trial record falls back conservatively: if a start timestamp
        // can still be parsed, retain it with tamper flag rather than resetting
        // to NOT_STARTED.
        final TrialRecord partial = TrialRecord.fromJson(payload);
        if (partial.isStarted) {
          return partial.copyWith(clockTamperDetected: true);
        }
        return const TrialRecord.notStarted();
      }
      return TrialRecord.fromJson(payload);
    } catch (_) {
      return const TrialRecord.notStarted();
    }
  }

  @override
  Future<void> saveTrialRecord(TrialRecord record) async {
    final Map<String, dynamic> payload = record.toJson();
    final Map<String, dynamic> envelope = <String, dynamic>{
      'payload': payload,
      'checksum': _computeChecksum(jsonEncode(payload)),
    };
    await _prefs.setString(trialRecordKey, jsonEncode(envelope));
  }

  @override
  Future<VerifiedProEntitlement?> loadVerifiedProEntitlement() async {
    final String? raw = _prefs.getString(verifiedProKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, dynamic>? payload =
          decoded['payload'] as Map<String, dynamic>?;
      final String? checksum = decoded['checksum'] as String?;
      if (payload == null || checksum == null) {
        return null;
      }
      final String expected = _computeChecksum(jsonEncode(payload));
      if (checksum != expected) {
        return null;
      }
      final VerifiedProEntitlement entitlement =
          VerifiedProEntitlement.fromJson(payload);
      // Production storage strictly accepts only StoreKit-verified records.
      if (entitlement.source != EntitlementSource.storeKitVerified ||
          !entitlement.hasStoreVerificationPayload) {
        return null;
      }
      return entitlement;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveVerifiedProEntitlement(
    VerifiedProEntitlement? entitlement,
  ) async {
    if (entitlement == null) {
      await _prefs.remove(verifiedProKey);
      return;
    }
    // Never write Debug-simulated entitlements into production storage.
    if (entitlement.source != EntitlementSource.storeKitVerified ||
        !entitlement.hasStoreVerificationPayload) {
      return;
    }
    final Map<String, dynamic> payload = entitlement.toJson();
    final Map<String, dynamic> envelope = <String, dynamic>{
      'payload': payload,
      'checksum': _computeChecksum(jsonEncode(payload)),
    };
    await _prefs.setString(verifiedProKey, jsonEncode(envelope));
  }

  /// Deterministic zero-dependency integrity checksum (not cryptographic DRM,
  /// solely detects plain-boolean/manual JSON tampering in local prefs; true
  /// authority on iOS is Apple StoreKit 2).
  static String _computeChecksum(String canonicalJson) {
    final List<int> bytes = utf8.encode('$_integritySalt|$canonicalJson');
    int h1 = 0x811C9DC5;
    int h2 = 0x01000193;
    for (final int b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) + h2 + b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }
}
