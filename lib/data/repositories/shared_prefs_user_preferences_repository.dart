import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/user_preferences_repository.dart';

class SharedPrefsUserPreferencesRepository
    implements UserPreferencesRepository {
  SharedPrefsUserPreferencesRepository(this._prefs);

  static const String profileKey = 'user_profile_v1';
  final SharedPreferences _prefs;

  @override
  Future<UserProfile> loadProfile() async {
    final String? raw = _prefs.getString(profileKey);
    if (raw == null || raw.isEmpty) {
      return const UserProfile();
    }
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(decoded);
    } catch (_) {
      return const UserProfile();
    }
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    await _prefs.setString(profileKey, jsonEncode(profile.toJson()));
  }

  @override
  Future<void> clearProfile() async {
    await _prefs.remove(profileKey);
  }
}
